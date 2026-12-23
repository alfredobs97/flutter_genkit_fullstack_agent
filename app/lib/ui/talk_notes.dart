import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../agent/agents.dart';
import '../agent/chat_items.dart';
import '../data/conference_store.dart';
import '../data/talk_times.dart';
import 'sticker.dart';
import 'theme.dart';

/// Talks that the agent starred or unstarred, by id, while that can be undone.
Map<String, String> agentTags(Agents agents) {
  final store = agents.store;
  return {
    for (final update in agents.planner.items.whereType<FavoritesUpdate>())
      if (store.canUndo(update.change)) ...{
        for (final id in update.change.added.keys)
          if (store.isFavorite(id)) id: 'Added by assistant',
        for (final id in update.change.removed.keys)
          if (!store.isFavorite(id)) id: 'Removed by assistant',
      },
  };
}

/// What the person should know about a talk before anything else.
List<Widget> talkNotes(
  ConferenceStore store,
  Talk talk, {
  required String? agentTag,
}) => [
  if (store.isFavorite(talk.id))
    if (store.clashesWith(talk) case final clashes when clashes.isNotEmpty)
      Tag(
        Icons.call_split,
        'Clashes with ${clashes.join(' and ')}',
        color: Pastel.salmon,
      ),
  if (agentTag != null) Tag(Icons.auto_awesome, agentTag),
  if (store.remindedTalkIds.contains(talk.id))
    const Tag(Icons.notifications_active, 'Reminder set'),
];

/// `09:50-10:30`
class TimeRange extends StatelessWidget {
  const TimeRange(this.start, this.end, {super.key});

  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text('${clockLabel(start)}-${clockLabel(end)}', style: mono(12)),
  );
}

/// The start of a row of the programme.
class TimeChip extends StatelessWidget {
  const TimeChip(this.time, {super.key});
  final DateTime time;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      child: Text(clockLabel(time), style: mono(12)),
    ),
  );
}

/// A break, for everybody.
class BreakSticker extends StatelessWidget {
  const BreakSticker(this.talk, {super.key});
  final Talk talk;

  @override
  Widget build(BuildContext context) => Sticker(
    color: Pastel.butter,
    radius: 16,
    depth: 0,
    child: CustomPaint(
      painter: const Stripes(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(talk.title, style: lightTheme.textTheme.titleSmall),
            TimeRange(talk.startsAt, talk.endsAt),
          ],
        ),
      ),
    ),
  );
}
