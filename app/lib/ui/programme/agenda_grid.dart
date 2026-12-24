import 'dart:math';

import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/conference_store.dart';
import '../../data/talk_times.dart';
import '../design/layout.dart';
import '../design/sticker.dart';
import '../design/theme.dart';
import 'break_sticker.dart';
import 'talk_block.dart';
import 'time_labels.dart';

/// One day with a column per room.
class AgendaGrid extends StatelessWidget {
  const AgendaGrid({
    super.key,
    required this.store,
    required this.talks,
    required this.rooms,
    required this.colorOf,
    required this.matches,
    required this.keyOf,
    required this.scroll,
    required this.onOpen,
    required this.tags,
    this.selectedId,
  });

  final ConferenceStore store;

  /// The talks of one day, in time order.
  final List<Talk> talks;

  /// Null is the column of talks without a room.
  final List<String?> rooms;
  final Color Function(String? room) colorOf;
  final bool Function(Talk talk) matches;
  final Key Function(Talk talk) keyOf;
  final ScrollController scroll;
  final ValueChanged<Talk> onOpen;
  final Map<String, String> tags;
  final String? selectedId;

  /// Between two stickers. The shadow falls here.
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final column = max(
        gridColumn(rooms.length),
        min(320.0, (box.maxWidth - gridGutter - gridEdge) / rooms.length),
      );
      final width = gridGutter + column * rooms.length + gridEdge;
      final grid = SizedBox(
        width: width,
        child: Column(
          children: [
            _roomNames(context, column),
            Expanded(
              child: SingleChildScrollView(
                controller: scroll,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + 16,
                ),
                child: _day(context, column),
              ),
            ),
          ],
        ),
      );
      if (width <= box.maxWidth) return grid;
      return _SidewaysScroll(child: grid);
    },
  );

  Widget _roomNames(BuildContext context, double column) => Padding(
    padding: const EdgeInsets.fromLTRB(gridGutter, 8, 0, 8),
    child: Row(
      children: [
        for (final room in rooms)
          Container(
            width: column,
            padding: const EdgeInsets.only(right: _gap),
            child: Sticker(
              color: colorOf(room),
              radius: 12,
              depth: 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Text(
                  room ?? 'Room not announced',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: lightTheme.textTheme.titleSmall,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _day(BuildContext context, double column) {
    final shortest = talks
        .where((talk) => !talk.isBreak)
        .map((talk) => talk.endsAt.difference(talk.startsAt).inMinutes)
        .reduce(min);
    // Titles need more lines in a narrow column.
    final perMinute =
        max(column < 150 ? 4.0 : 2.9, 56 / shortest) * labelScaleOf(context);
    double y(DateTime time) =>
        time.difference(talks.first.startsAt).inMinutes * perMinute;

    return SizedBox(
      height: talks.map((talk) => y(talk.endsAt)).reduce(max),
      child: Stack(
        children: [
          for (final start in {for (final talk in talks) talk.startsAt})
            Positioned(
              left: 0,
              right: 0,
              top: y(start) + 1,
              child: CustomPaint(
                painter: DashedTop(
                  Theme.of(context).colorScheme.surfaceContainerHigh,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 0, 0),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: TimeChip(start),
                  ),
                ),
              ),
            ),
          // A talk during a break stays on top of it.
          for (final talk in [
            ...talks.where((talk) => talk.isBreak),
            ...talks.where((talk) => !talk.isBreak),
          ])
            Positioned(
              key: ValueKey(talk.id),
              left: _isForAll(talk)
                  ? gridGutter
                  : gridGutter + rooms.indexOf(talk.room) * column,
              width: _isForAll(talk)
                  ? column * rooms.length - _gap
                  : column - _gap,
              top: y(talk.startsAt) + 5,
              height: y(talk.endsAt) - y(talk.startsAt) - 8,
              child: talk.isBreak
                  ? BreakSticker(talk)
                  : TalkBlock(
                      key: keyOf(talk),
                      store: store,
                      talk: talk,
                      color: colorOf(talk.room),
                      tag: tags[talk.id],
                      showRoom: _isForAll(talk),
                      isMatch: matches(talk),
                      selected: talk.id == selectedId,
                      onOpen: onOpen,
                    ),
            ),
        ],
      ),
    );
  }

  /// With nothing else at the same time, it takes the whole row.
  bool _isForAll(Talk talk) =>
      talk.isBreak ||
      !talks.any(
        (other) =>
            other != talk &&
            overlaps(talk.startsAt, talk.endsAt, other.startsAt, other.endsAt),
      );
}

/// A visible scrollbar needs a controller of its own.
class _SidewaysScroll extends StatefulWidget {
  const _SidewaysScroll({required this.child});
  final Widget child;

  @override
  State<_SidewaysScroll> createState() => _SidewaysScrollState();
}

class _SidewaysScrollState extends State<_SidewaysScroll> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _scroll,
    child: SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      child: widget.child,
    ),
  );
}
