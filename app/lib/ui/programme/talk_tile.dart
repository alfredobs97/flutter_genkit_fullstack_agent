import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/conference_store.dart';
import '../../data/talk_times.dart';
import '../design/sticker.dart';
import 'break_sticker.dart';
import 'programme_row.dart';
import 'star_button.dart';
import 'talk_notes.dart';
import 'time_labels.dart';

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
