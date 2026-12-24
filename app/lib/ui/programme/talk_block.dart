import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/conference_store.dart';
import '../../data/talk_times.dart';
import '../design/colors.dart';
import '../design/layout.dart';
import '../design/sticker.dart';
import '../design/theme.dart';
import 'star_button.dart';
import 'time_labels.dart';

/// One talk in the grid.
class TalkBlock extends StatelessWidget {
  const TalkBlock({
    super.key,
    required this.store,
    required this.talk,
    required this.color,
    required this.onOpen,
    this.tag,
    this.showRoom = false,
    this.isMatch = true,
    this.selected = false,
  });

  final ConferenceStore store;
  final Talk talk;
  final Color color;
  final ValueChanged<Talk> onOpen;
  final String? tag;
  final bool showRoom;

  /// A talk that the search does not match keeps its place, but is empty.
  final bool isMatch;
  final bool selected;

  /// Less height than this leaves one line for the title and one below it.
  static const _lowHeight = 90.0;

  /// In less width, the notes go above each other.
  static const _narrowWidth = 150.0;

  /// Keeps text clear of the star.
  static const _starWidth = 38.0;

  @override
  Widget build(BuildContext context) => !isMatch
      ? Opacity(
          opacity: 0.25,
          child: Sticker(
            color: color,
            depth: 0,
            radius: 16,
            child: const SizedBox.expand(),
          ),
        )
      : Sticker(
          color: color,
          radius: 16,
          depth: 3,
          selected: selected,
          onTap: () => onOpen(talk),
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Positioned.fill(child: _content(context, box)),
                Align(
                  alignment: box.maxHeight < _lowHeight
                      ? Alignment.topRight
                      : Alignment.bottomRight,
                  child: StarButton(store: store, talk: talk),
                ),
              ],
            ),
          ),
        );

  Widget _content(BuildContext context, BoxConstraints box) {
    final scale = labelScaleOf(context);
    final isNarrow = box.maxWidth < _narrowWidth;
    final isLow = box.maxHeight < _lowHeight;
    final clash =
        store.isFavorite(talk.id) && store.clashesWith(talk).isNotEmpty
        ? const Tag(Icons.call_split, 'Clash', color: Pastel.salmon)
        : null;
    final agent = tag == null
        ? null
        : Tag(Icons.auto_awesome, tag!, iconOnly: isNarrow);
    // Long words such as "Accessibility" must fit in a narrow column.
    final fontSize = (box.maxWidth / 7.8).clamp(12.0, 16.0);
    // What the title leaves free: padding, the time, and the footer.
    final footerHeight = !isNarrow
        ? 24
        : clash == null && agent == null
        ? 32
        : 54;
    final titleHeight = box.maxHeight - 18 - (18 + footerHeight) * scale;
    final titleLines = titleHeight / (fontSize * 1.2 * scale);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(right: isLow ? _starWidth : 0),
            child: Text(
              talk.title,
              maxLines: isLow ? 1 : titleLines.floor().clamp(1, 6),
              overflow: TextOverflow.ellipsis,
              style: lightTheme.textTheme.titleSmall?.copyWith(
                fontSize: fontSize,
              ),
            ),
          ),
          if (!isLow)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TimeRange(talk.startsAt, talk.endsAt),
                  if (showRoom && talk.room != null) Text(talk.room!),
                ],
              ),
            ),
          Expanded(
            child: Container(
              alignment: Alignment.bottomLeft,
              padding: EdgeInsets.only(right: isNarrow ? 0 : _starWidth),
              child: isNarrow && !isLow
                  ? _narrowFooter(clash, agent)
                  : _footer(clash, agent, isLow: isLow),
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(Widget? clash, Widget? agent, {required bool isLow}) =>
      clash == null && agent == null
      ? _speakers(maxLines: isLow ? 1 : 2)
      : FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(spacing: 4, children: [?clash, ?agent]),
        );

  Widget _narrowFooter(Widget? clash, Widget? agent) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 3,
    children: [
      // The clash is wider than the free space beside the star.
      if (clash != null)
        Padding(
          padding: EdgeInsets.only(bottom: agent == null ? 32 : 9),
          child: clash,
        )
      else
        Padding(
          padding: const EdgeInsets.only(right: _starWidth),
          child: _speakers(maxLines: 2),
        ),
      ?agent,
    ],
  );

  Widget _speakers({required int maxLines}) => Text(
    talk.speakers.join(', '),
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: lightTheme.textTheme.bodyMedium?.copyWith(fontSize: 12, height: 1.2),
  );
}
