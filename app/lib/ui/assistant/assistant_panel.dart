import 'package:conference_contract/conference_contract.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/agent_runner.dart';
import '../../agent/agents.dart';
import '../design/colors.dart';
import '../design/layout.dart';
import '../design/sticker.dart';
import 'chat_cards.dart';
import 'run_status.dart';
import 'under_the_hood.dart';

/// The planner agent, and behind a switch the log of what both agents do.
///
/// The home page gives it a [GlobalKey], so when the layout changes the panel
/// moves with its draft and its open question instead of starting again.
class AssistantPanel extends StatefulWidget {
  const AssistantPanel({
    super.key,
    required this.agents,
    required this.onShowTalk,
    this.onOpenMyDay,
    this.title,
    this.hasLogSwitch = true,
  });

  final Agents agents;

  /// Shows a talk in the agenda.
  final ValueChanged<String> onShowTalk;

  /// Null when My Day is already visible next to the chat.
  final VoidCallback? onOpenMyDay;

  /// Replaces the name of the panel.
  final Widget? title;

  /// False when the log has a pane of its own.
  final bool hasLogSwitch;

  @override
  State<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends State<AssistantPanel> {
  /// With less height, the conversation needs the place of the header.
  static const _headerNeeds = 200.0;

  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _underTheHood = false;

  AgentRunner<PlannerState> get _planner => widget.agents.planner;

  void _send() {
    if (_planner.busy || _input.text.trim().isEmpty) return;
    _planner.send(_input.text);
    _input.clear();
    // The answer, or a question that waits for it, appears at the end.
    _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showLog = _underTheHood && widget.hasLogSwitch;
    return ListenableBuilder(
      listenable: Listenable.merge([
        _planner,
        widget.agents.importer,
        widget.agents.store,
      ]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            if (box.maxHeight >= _headerNeeds)
              _header(context, width: box.maxWidth, showLog: showLog),
            Expanded(
              child: IndexedStack(
                index: showLog ? 1 : 0,
                sizing: StackFit.expand,
                children: [
                  ExcludeFocus(
                    excluding: showLog,
                    child: _conversation(context),
                  ),
                  UnderTheHood(log: widget.agents.log),
                ],
              ),
            ),
            _composer(context),
          ],
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context, {
    required double width,
    required bool showLog,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
    child: Row(
      children: [
        Expanded(
          child: DefaultTextStyle.merge(
            style: Theme.of(context).textTheme.titleLarge,
            child:
                widget.title ??
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(showLog ? 'Under the hood' : 'Assistant'),
                ),
          ),
        ),
        IconButton(
          tooltip: 'New conversation',
          icon: const Icon(Icons.restart_alt),
          onPressed: _planner.items.isEmpty ? null : _planner.startOver,
        ),
        if (widget.hasLogSwitch)
          _LogSwitch(
            isOn: showLog,
            // Tabs in the header leave less room for a label.
            hasLabel:
                width >=
                labelScaleOf(context) * (widget.title == null ? 350 : 540),
            onPressed: () => setState(() => _underTheHood = !_underTheHood),
          ),
      ],
    ),
  );

  Widget _conversation(BuildContext context) {
    final items = _planner.items;
    final children = <Widget>[
      if (items.isEmpty)
        Text(
          'Tell me what you like, when you must leave or who you want to '
          'meet. I can star talks, ask you and set reminders.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      for (final item in items)
        ChatItemView(
          item: item,
          store: widget.agents.store,
          onOpenMyDay: widget.onOpenMyDay,
          onShowTalk: widget.onShowTalk,
        ),
      if (_planner.busy && !_planner.isWaitingForPerson)
        Working(runner: _planner),
      if (_planner.error case final error?)
        ErrorCard(
          message: error,
          hint: 'You can still plan your day by hand.',
          onRetry: _planner.retry,
        ),
      if (items.isEmpty) _Suggestions(onSelected: _planner.send),
    ];

    // Reversed, so the newest message stays in view while it grows.
    return SelectionArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ListView.separated(
          controller: _scroll,
          reverse: true,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) {
            final position = children.length - 1 - index;
            return Align(
              key: position < items.length ? ObjectKey(items[position]) : null,
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: children[position],
              ),
            );
          },
          // Keeps the text of an open question when messages arrive below it.
          findItemIndexCallback: (key) {
            final position = items.indexWhere((item) => ObjectKey(item) == key);
            return position < 0 ? null : children.length - 1 - position;
          },
        ),
      ),
    );
  }

  Widget _composer(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: CallbackShortcuts(
            // Shift+Enter is not caught, so it still starts a new line.
            bindings: {const SingleActivator(LogicalKeyboardKey.enter): _send},
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              textInputAction: isTouchPlatform
                  ? TextInputAction.send
                  : TextInputAction.newline,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Ask about your day',
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _planner.busy
            ? RoundButton(
                tooltip: 'Stop',
                icon: Icons.stop,
                color: Pastel.salmon,
                onPressed: _planner.stop,
              )
            : RoundButton(
                tooltip: 'Send',
                icon: Icons.arrow_upward,
                color: Pastel.amber,
                onPressed: _send,
              ),
      ],
    ),
  );
}

class _LogSwitch extends StatelessWidget {
  const _LogSwitch({
    required this.isOn,
    required this.hasLabel,
    required this.onPressed,
  });

  final bool isOn;
  final bool hasLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = isOn ? 'Back to the chat' : 'Under the hood';
    final icon = Icon(
      isOn ? Icons.chat_bubble_outline : Icons.account_tree_outlined,
    );
    return hasLabel
        ? TextButton.icon(onPressed: onPressed, icon: icon, label: Text(label))
        : IconButton(tooltip: label, onPressed: onPressed, icon: icon);
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.onSelected});
  final ValueChanged<String> onSelected;

  static const _texts = [
    'Plan my day around what you know about me',
    "I'm new to Flutter, into AI, and must leave at 15:30",
    'Which talks are good for meeting people?',
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      for (final text in _texts)
        OutlinedButton(
          onPressed: () => onSelected(text),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(text),
          ),
        ),
    ],
  );
}
