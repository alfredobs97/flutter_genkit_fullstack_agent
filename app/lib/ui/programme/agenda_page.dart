import 'package:conference_contract/conference_contract.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../../data/conference_store.dart';
import '../../data/talk_times.dart';
import '../design/layout.dart';
import '../design/sticker.dart';
import 'agenda_grid.dart';
import 'page_header.dart';
import 'programme_filters.dart';
import 'programme_selection.dart';
import 'room_colors.dart';
import 'talk_notes.dart';
import 'talk_tile.dart';

class AgendaPage extends StatefulWidget {
  const AgendaPage({
    super.key,
    required this.agents,
    required this.view,
    required this.onOpen,
    this.selectedId,
    this.actions = const [],
  });

  final Agents agents;
  final ProgrammeSelection view;
  final ValueChanged<Talk> onOpen;
  final String? selectedId;
  final List<Widget> actions;

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  final _scroll = ScrollController();
  final _keys = <String, GlobalKey>{};
  List<Talk> _shown = [];
  Object? _placedFor;
  bool _placing = false;

  ConferenceStore get _store => widget.agents.store;
  ProgrammeSelection get _view => widget.view;

  bool _matches(Talk talk) {
    if (_view.room != null && talk.room != _view.room) return false;
    final text = [talk.title, ...talk.speakers, ?talk.description].join(' ');
    final search = _view.search.text.trim().toLowerCase();
    return text.toLowerCase().contains(search);
  }

  /// Two talks at once in one room, or next to a break, would cover each other.
  /// Very short talks would need such a scale that the day becomes endless.
  static bool _canBeDrawn(List<Talk> talks) {
    for (final (index, a) in talks.indexed) {
      final length = a.endsAt.difference(a.startsAt);
      if (!a.isBreak && length.inMinutes < 10) return false;
      for (final b in talks.skip(index + 1)) {
        final sameSpace = a.isBreak || b.isBreak || a.room == b.room;
        if (sameSpace && overlaps(a.startsAt, a.endsAt, b.startsAt, b.endsAt)) {
          return false;
        }
      }
    }
    return true;
  }

  bool _rememberAnchor(ScrollEndNotification notification) {
    if (_placing || notification.metrics.axis != Axis.vertical) return false;
    if (_scroll.offset <= 0) {
      _view.anchorTalkId = null;
      return false;
    }
    for (final talk in _shown) {
      final box = _keys[talk.id]?.currentContext?.findRenderObject();
      if (box == null) continue;
      final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0);
      if (top.offset >= _scroll.offset - 1) {
        _view.anchorTalkId = talk.id;
        break;
      }
    }
    return false;
  }

  /// After a change of [form], brings the same talk back into view.
  void _keepPlace(Object form) {
    if (form == _placedFor) return;
    _placedFor = form;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _placing = true;
      final anchor = _keys[_view.anchorTalkId]?.currentContext;
      anchor == null ? _scroll.jumpTo(0) : Scrollable.ensureVisible(anchor);
      _placing = false;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_store, _view, widget.agents.planner]),
    builder: (context, _) =>
        LayoutBuilder(builder: (context, box) => _page(context, box.maxWidth)),
  );

  Widget _page(BuildContext context, double width) {
    final conference = _store.conference;
    if (conference == null) return const SizedBox.shrink();
    final day = _view.dayIn(_store);
    final talks = [
      for (final talk in _store.talks)
        if (dayOf(talk.startsAt) == day) talk,
    ];
    final rooms =
        {
          for (final talk in talks)
            if (!talk.isBreak &&
                (_view.room == null || talk.room == _view.room))
              talk.room,
        }.toList()..sort(
          (a, b) => a == null
              ? 1
              : b == null
              ? -1
              : a.compareTo(b),
        );
    final canBeGrid =
        fitsGrid(context, width: width, rooms: rooms.length) &&
        _canBeDrawn(talks);
    final isGrid = canBeGrid && !_view.preferList;
    final matching = talks.where(_matches).toList();
    _shown = isGrid ? talks : matching;
    _keepPlace((isGrid, width, day, _view.jumps));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: conference.name,
          toolsInUse:
              _view.search.text.isNotEmpty ||
              _view.room != null ||
              _view.preferList,
          actions: widget.actions,
          tools: [
            Expanded(
              child: TextField(
                controller: _view.search,
                onChanged: (_) => _view.update(() {}),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Search',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            RoomFilter(store: _store, view: _view),
            if (canBeGrid)
              RoundButton(
                tooltip: isGrid ? 'Show as list' : 'Show as grid',
                icon: isGrid ? Icons.view_agenda : Icons.grid_view,
                onPressed: () => _view.update(() => _view.preferList = isGrid),
              ),
          ],
        ),
        DayTabs(store: _store, view: _view),
        const Divider(),
        Expanded(
          child: matching.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No talk matches these filters.',
                    textAlign: TextAlign.center,
                  ),
                )
              : NotificationListener<ScrollEndNotification>(
                  onNotification: _rememberAnchor,
                  child: isGrid
                      ? _grid(context, talks, rooms)
                      : _list(context, matching),
                ),
        ),
      ],
    );
  }

  Widget _grid(BuildContext context, List<Talk> talks, List<String?> rooms) =>
      AgendaGrid(
        store: _store,
        talks: talks,
        rooms: rooms,
        colorOf: roomColorsOf(_store),
        matches: _matches,
        keyOf: _keyOf,
        scroll: _scroll,
        onOpen: widget.onOpen,
        tags: agentTags(widget.agents),
        selectedId: widget.selectedId,
      );

  /// Not a lazy list: only a talk that exists can be scrolled into view, and
  /// one day is short.
  Widget _list(BuildContext context, List<Talk> talks) {
    final colorOf = roomColorsOf(_store);
    final tags = agentTags(widget.agents);
    return SingleChildScrollView(
      controller: _scroll,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, talk) in talks.indexed)
                TalkTile(
                  key: _keyOf(talk),
                  store: _store,
                  talk: talk,
                  color: colorOf(talk.room),
                  tag: tags[talk.id],
                  selected: talk.id == widget.selectedId,
                  showTime: index == 0 || talks[index - 1].start != talk.start,
                  onOpen: widget.onOpen,
                ),
              SizedBox(height: MediaQuery.paddingOf(context).bottom + 24),
            ],
          ),
        ),
      ),
    );
  }

  Key _keyOf(Talk talk) => _keys.putIfAbsent(talk.id, GlobalKey.new);
}
