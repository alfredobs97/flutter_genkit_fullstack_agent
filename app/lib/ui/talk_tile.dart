import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../data/conference_store.dart';
import '../data/talk_times.dart';
import 'layout.dart';
import 'star_button.dart';
import 'sticker.dart';
import 'talk_notes.dart';

/// One line of a list: when it starts, and a sticker.
class ProgrammeRow extends StatelessWidget {
  const ProgrammeRow({
    super.key,
    required this.start,
    required this.child,
    this.showTime = true,
  });

  final DateTime start;
  final Widget child;

  /// Parallel talks only print the time once.
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final scale = labelScaleOf(context);
    final time = showTime ? TimeChip(start) : null;
    return CustomPaint(
      painter: showTime
          ? DashedTop(Theme.of(context).colorScheme.surfaceContainerHigh)
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
        // Very large text needs the whole width, so the time goes above it.
        child: scale > 1.4
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  if (time != null)
                    Align(alignment: Alignment.centerLeft, child: time),
                  child,
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 56 * scale,
                    child: Align(alignment: Alignment.topLeft, child: time),
                  ),
                  Expanded(child: child),
                ],
              ),
      ),
    );
  }
}

class TalkTile extends StatelessWidget {
  const TalkTile({
    super.key,
    required this.store,
    required this.talk,
    required this.onOpen,
    required this.color,
    this.selected = false,
    this.showTime = true,
    this.reason,
    this.tag,
  });

  final ConferenceStore store;
  final Talk talk;
  final ValueChanged<Talk> onOpen;

  /// The colour of its room.
  final Color color;
  final bool selected;
  final bool showTime;

  /// Why the plan includes this talk.
  final String? reason;

  /// What the agent did to this talk, see [agentTags].
  final String? tag;

  @override
  Widget build(BuildContext context) => ProgrammeRow(
    start: talk.startsAt,
    showTime: showTime,
    child: talk.isBreak
        ? BreakSticker(talk)
        : Sticker(
            color: color,
            selected: selected,
            onTap: () => onOpen(talk),
            child: Builder(builder: _content),
          ),
  );

  Widget _content(BuildContext context) => Stack(
    children: [
      Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 40),
              child: Text(
                talk.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TimeRange(talk.startsAt, talk.endsAt),
                if (talk.room case final room?) Text(room),
              ],
            ),
            if (talk.speakers.isNotEmpty) Text(talk.speakers.join(', ')),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: talkNotes(store, talk, agentTag: tag),
            ),
            if (reason case final reason?) Text(reason),
          ],
        ),
      ),
      Align(
        alignment: Alignment.topRight,
        child: StarButton(store: store, talk: talk),
      ),
    ],
  );
}
