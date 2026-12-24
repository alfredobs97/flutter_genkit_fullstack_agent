import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../../agent/chat_items.dart';
import '../../data/talk_times.dart';
import '../assistant/chat_cards.dart';
import '../assistant/run_status.dart';
import '../design/device_card.dart';
import 'import_form.dart';

/// From a web address to an agenda: form, live progress and review.
class ImportPanel extends StatelessWidget {
  const ImportPanel({super.key, required this.agents, this.onOpened});

  final Agents agents;

  /// After the person accepted a conference here.
  final VoidCallback? onOpened;

  void _open(Conference conference) {
    agents.openConference(conference);
    onOpened?.call();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([agents.importer, agents.review]),
    builder: (context, _) {
      final importer = agents.importer;
      if (importer.items.isEmpty) {
        return ImportForm(
          sampleSite: '${agents.serverUrl}$sampleSitePath',
          onImport: agents.importFrom,
          onSample: () => _open(
            sampleConference(DateTime.now().add(const Duration(days: 1))),
          ),
        );
      }
      final review = agents.review.value;
      final found = importer.preview?.conference?.talks.length ?? 0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          for (final call in importer.serverCalls.all)
            if (call.input case {'url': final String url})
              call.output == null
                  ? IconLine(Icons.more_horiz, 'Reading $url')
                  : IconLine(Icons.check, 'Read $url'),
          if (found > 0) IconLine(Icons.star, '$found sessions found'),
          for (final item in importer.items)
            if (item is! UserMessage)
              ChatItemView(
                key: ObjectKey(item),
                item: item,
                store: agents.store,
              ),
          if (importer.error case final error?)
            ErrorCard(message: error, onRetry: importer.retry),
          if (review != null)
            _Review(
              review,
              replaces: agents.store.conference?.name,
              onAccept: () => _open(review),
            ),
          if (importer.busy) ...[
            if (!importer.isWaitingForPerson) Working(runner: importer),
            OutlinedButton(
              onPressed: agents.cancelImport,
              child: const Text('Cancel import'),
            ),
          ] else
            TextButton(
              onPressed: agents.cancelImport,
              child: Text(
                review == null || agents.store.conference == null
                    ? 'Try another website'
                    : 'Keep the current one',
              ),
            ),
        ],
      );
    },
  );
}

class _Review extends StatelessWidget {
  const _Review(
    this.conference, {
    required this.replaces,
    required this.onAccept,
  });

  final Conference conference;
  final String? replaces;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final talks = conference.talks;
    final days = {for (final talk in talks) dayOf(talk.startsAt)}.toList()
      ..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${conference.name}, ${talks.length} sessions',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(days.map(dayLabel).join(', ')),
        const SizedBox(height: 8),
        if (replaces != null)
          Text('It replaces $replaces with its favorites, plan and reminders.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: onAccept, child: const Text('Use this agenda')),
      ],
    );
  }
}
