import 'package:material_ui/material_ui.dart';

import '../../agent/chat_items.dart';
import '../../data/conference_store.dart';
import '../design/colors.dart';
import '../design/device_card.dart';
import '../design/theme.dart';

/// ASK. The agent waits until one of these buttons is tapped.
class QuestionCard extends StatefulWidget {
  const QuestionCard(this.question, {super.key});
  final Question question;

  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard>
    with AutomaticKeepAliveClientMixin {
  final _other = TextEditingController();

  /// A half-written answer must survive being scrolled away.
  @override
  bool get wantKeepAlive => widget.question.isOpen;

  void _reply(String? answer) {
    setState(() => widget.question.reply(answer));
    updateKeepAlive();
  }

  void _replyOther() {
    final text = _other.text.trim();
    if (text.isNotEmpty) _reply(text);
  }

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final question = widget.question;
    if (!question.isOpen) {
      return _Outcome(
        question.cancelled
            ? 'Cancelled'
            : question.answer == null
            ? 'Skipped'
            : 'You said: ${question.answer}',
      );
    }
    return DeviceCard(
      icon: Icons.call_split,
      label: 'Your call',
      color: Pastel.periwinkle,
      children: [
        Text(question.input.question, style: lightTheme.textTheme.titleMedium),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final option in question.input.options)
              FilledButton.tonal(
                onPressed: () => _reply(option),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(option),
                ),
              ),
          ],
        ),
        Row(
          spacing: 4,
          children: [
            Expanded(
              child: TextField(
                controller: _other,
                onSubmitted: (_) => _replyOther(),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Something else',
                  suffixIcon: IconButton(
                    tooltip: 'Send answer',
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _replyOther,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () => _reply(null),
              child: const Text('Skip'),
            ),
          ],
        ),
      ],
    );
  }
}

/// APPROVE. Nothing is scheduled without a tap on "Allow".
class ApprovalCard extends StatefulWidget {
  const ApprovalCard(this.approval, {super.key, required this.store});

  final ReminderApproval approval;
  final ConferenceStore store;

  @override
  State<ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends State<ApprovalCard> {
  void _reply(bool allow) => setState(() => widget.approval.reply(allow));

  String get _outcome {
    final ReminderApproval(:answer, :cancelled, :result) = widget.approval;
    if (cancelled) return 'Cancelled';
    if (answer != true) return 'You said no';
    if (result == null) return 'Scheduling';
    final count = result.scheduledTalkIds.length;
    return [
      if (count > 0) '$count ${count == 1 ? 'reminder' : 'reminders'} set.',
      ?result.problem,
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.approval.isOpen) return _Outcome(_outcome);
    final input = widget.approval.input;
    final minutes = input.minutesBefore;
    return DeviceCard(
      icon: Icons.notifications_none,
      label: 'Needs your permission',
      color: Pastel.pink,
      children: [
        Text(
          minutes == 0
              ? 'Notify you when these start?'
              : 'Notify you $minutes minutes before these?',
          style: lightTheme.textTheme.titleMedium,
        ),
        for (final id in input.talkIds)
          IconLine(
            Icons.star,
            widget.store.talk(id)?.title ?? 'Unknown talk "$id"',
          ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => _reply(true),
                child: const Text('Allow'),
              ),
            ),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _reply(false),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text("Don't allow", textAlign: TextAlign.center),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A finished request, folded into one line.
class _Outcome extends StatelessWidget {
  const _Outcome(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      IconLine(Icons.subdirectory_arrow_right, text);
}
