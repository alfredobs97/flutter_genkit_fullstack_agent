import 'package:conference_contract/conference_contract.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../../data/conference_store.dart';
import '../assistant/assistant_panel.dart';
import '../assistant/under_the_hood.dart';
import '../design/layout.dart';
import '../design/pane.dart';
import '../design/sticker.dart';
import '../import/import_dialog.dart';
import '../programme/agenda_page.dart';
import '../programme/my_day_page.dart';
import '../programme/programme_selection.dart';
import '../programme/talk_details.dart';
import 'about_me_dialog.dart';
import 'navigation.dart';
import 'shared_pane.dart';
import 'welcome.dart';

/// Owns what the person is doing, and arranges the same few panes for each
/// [WindowLayout]. Nothing here is lost when the window changes or folds.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.agents});

  final Agents agents;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _view = ProgrammeSelection();
  final _assistantKey = GlobalKey();
  final _assistantFocus = FocusNode(canRequestFocus: false);
  final _talkFocus = FocusNode(canRequestFocus: false);

  HomeTab _tab = HomeTab.agenda;
  String? _selectedId;

  /// Which of the two is in front when they share a pane.
  bool _talkInFront = false;
  bool _sheetOpen = false;

  Conference? _conference;
  bool _needsYou = false;

  Agents get _agents => widget.agents;
  ConferenceStore get _store => _agents.store;
  Talk? get _selected => _store.talk(_selectedId ?? '');

  @override
  void initState() {
    super.initState();
    _conference = _store.conference;
    _store.addListener(_onStore);
    _agents.planner.addListener(_onPlanner);
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    _agents.planner.removeListener(_onPlanner);
    _view.dispose();
    _assistantFocus.dispose();
    _talkFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The window grew: the talk moves from its sheet to a pane.
    if (_sheetOpen && layoutOf(context).hasTalkPane) {
      _sheetOpen = false;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => Navigator.of(context).pop(),
      );
    }
  }

  void _onStore() {
    if (_store.conference == _conference) {
      // The number of stars on the bar may have changed.
      return setState(() {});
    }
    setState(() {
      _conference = _store.conference;
      _selectedId = null;
      _talkInFront = false;
      _tab = HomeTab.agenda;
    });
    _view.clear();
  }

  void _onPlanner() {
    final needsYou = _agents.planner.isWaitingForPerson;
    if (needsYou == _needsYou) return;
    setState(() {
      _needsYou = needsYou;
      // Do not take away a talk that the person is reading.
      if (needsYou && !_talkFocus.hasFocus) _talkInFront = false;
    });
  }

  // Actions

  void _openTab(HomeTab tab) => setState(() {
    _tab = tab;
    // In tabletop the talk covers the page.
    if (layoutOf(context) == WindowLayout.tabletop) _selectedId = null;
  });

  Future<void> _openTalk(Talk talk) async {
    setState(() {
      _selectedId = talk.id;
      _talkInFront = true;
    });
    if (layoutOf(context).hasTalkPane) return;
    _sheetOpen = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => TalkDetails(
        agents: _agents,
        talk: talk,
        onClose: () => Navigator.pop(context),
      ),
    );
    if (!mounted || !_sheetOpen) return;
    _sheetOpen = false;
    _closeTalk();
  }

  void _closeTalk() => setState(() {
    _selectedId = null;
    _talkInFront = false;
  });

  void _showInAgenda(String talkId) {
    final talk = _store.talk(talkId);
    if (talk == null) return;
    _openTab(HomeTab.agenda);
    _view.showTalk(talk);
  }

  // Panes

  List<Widget> get _actions => [
    RoundButton(
      tooltip: 'About me',
      icon: Icons.badge_outlined,
      onPressed: () => showAboutMe(context, _store),
    ),
    RoundButton(
      tooltip: 'Open another conference',
      icon: Icons.travel_explore,
      onPressed: () => showImportDialog(context, _agents),
    ),
  ];

  Widget _agenda({List<Widget> actions = const []}) => AgendaPage(
    agents: _agents,
    view: _view,
    selectedId: _selectedId,
    onOpen: _openTalk,
    actions: actions,
  );

  Widget _myDay({List<Widget> actions = const []}) => MyDayPage(
    agents: _agents,
    view: _view,
    selectedId: _selectedId,
    onOpen: _openTalk,
    actions: actions,
  );

  /// Where the assistant is not a page, its tab shows the agenda.
  Widget _page({List<Widget> actions = const []}) => _tab == HomeTab.myDay
      ? _myDay(actions: actions)
      : _agenda(actions: actions);

  Widget _assistant({Widget? title, bool isWall = false}) => Focus(
    key: _assistantKey,
    focusNode: _assistantFocus,
    child: AssistantPanel(
      agents: _agents,
      title: title,
      hasLogSwitch: !isWall,
      onShowTalk: _showInAgenda,
      onOpenMyDay: isWall ? null : () => _openTab(HomeTab.myDay),
    ),
  );

  Widget _talk(Talk talk) => Focus(
    focusNode: _talkFocus,
    child: Pane(
      child: TalkDetails(agents: _agents, talk: talk, onClose: _closeTalk),
    ),
  );

  Widget _tabs() => PageTabs(selected: _tab, onSelected: _openTab);

  Widget _rail({required bool withAssistant, bool isSlim = false}) => HomeRail(
    selected: _tab,
    onSelected: _openTab,
    actions: _actions,
    withAssistant: withAssistant,
    isSlim: isSlim,
  );

  Widget _sharedPane() => SharedPane(
    talk: _selected == null ? null : _talk(_selected!),
    talkInFront: _talkInFront,
    needsYou: _needsYou,
    onSwitch: (talkInFront) => setState(() => _talkInFront = talkInFront),
    assistant: (tabs) => _assistant(title: tabs),
  );

  /// A talk hangs above [below], which has all the height without it.
  Widget _talkAbove(Widget below) => LayoutBuilder(
    builder: (context, box) => Column(
      children: [
        if (_selected case final talk?)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.45),
            child: _talk(talk),
          ),
        Expanded(child: Pane(child: below)),
      ],
    ),
  );

  // Layouts

  /// One page at a time. The assistant stays alive behind the others.
  Widget _pages({List<Widget> actions = const []}) {
    final isAssistant = _tab == HomeTab.assistant;
    return IndexedStack(
      index: isAssistant ? 1 : 0,
      sizing: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: isAssistant,
          child: _page(actions: actions),
        ),
        ExcludeFocus(
          excluding: !isAssistant,
          // The other pages scroll below the bar, but a chat must not.
          child: SafeArea(child: _assistant()),
        ),
      ],
    );
  }

  Widget _short() => Row(
    children: [
      _rail(withAssistant: true, isSlim: true),
      Expanded(child: _pages()),
      if (_selected case final talk?)
        Flexible(child: SizedBox(width: 360, child: _talk(talk))),
    ],
  );

  Widget _book() => FoldSplit(
    fold: foldOf(context)!,
    first: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
          child: Row(
            spacing: 6,
            children: [
              Expanded(child: _tabs()),
              ..._actions,
            ],
          ),
        ),
        Expanded(child: _page()),
      ],
    ),
    second: _sharedPane(),
  );

  Widget _tabletop() {
    // The keyboard covers the lower half, so the chat moves up meanwhile.
    final chatIsUp =
        MediaQuery.viewInsetsOf(context).bottom > 0 && _assistantFocus.hasFocus;
    return FoldSplit(
      fold: foldOf(context)!,
      first: chatIsUp
          ? _assistant()
          : _selected == null
          ? _page(actions: _actions)
          : Center(child: _talk(_selected!)),
      second: chatIsUp
          ? const SizedBox.shrink()
          : Pane(child: _assistant(title: _tabs())),
    );
  }

  Widget _medium() {
    if (!hasRoomForDock(context)) {
      return Row(
        children: [
          _rail(withAssistant: true),
          Expanded(child: _pages()),
        ],
      );
    }
    return Row(
      children: [
        _rail(withAssistant: false),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => Column(
              children: [
                Expanded(child: _page()),
                SizedBox(
                  height: box.maxHeight * 0.4,
                  child: Pane(child: _assistant()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _expanded() => Row(
    children: [
      _rail(withAssistant: false),
      Expanded(child: _page()),
      SizedBox(width: 376, child: _sharedPane()),
    ],
  );

  Widget _large() => Row(
    children: [
      _rail(withAssistant: false),
      Expanded(child: _page()),
      SizedBox(width: 400, child: _talkAbove(_assistant())),
    ],
  );

  Widget _wall() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 2200),
      child: Row(
        children: [
          SizedBox(width: 320, child: _myDay()),
          Expanded(child: _agenda(actions: _actions)),
          SizedBox(width: 360, child: _talkAbove(_log())),
          SizedBox(width: 420, child: Pane(child: _assistant(isWall: true))),
        ],
      ),
    ),
  );

  Widget _log() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          'Under the hood',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      Expanded(
        child: ListenableBuilder(
          listenable: Listenable.merge([_agents.planner, _agents.importer]),
          builder: (_, _) => UnderTheHood(log: _agents.log),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final layout = layoutOf(context);
    final isWelcome = _conference == null;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _closeTalk},
      // Without a focused child, Escape would not arrive.
      child: FocusScope(
        autofocus: true,
        child: Scaffold(
          // In tabletop the fold must stay in the middle.
          resizeToAvoidBottomInset: layout != WindowLayout.tabletop,
          body: isWelcome
              ? Welcome(agents: _agents)
              : switch (layout) {
                  WindowLayout.book => _book(),
                  WindowLayout.tabletop => _tabletop(),
                  WindowLayout.compact => SafeArea(
                    bottom: false,
                    child: _pages(actions: _actions),
                  ),
                  WindowLayout.short => SafeArea(child: _short()),
                  WindowLayout.medium => SafeArea(child: _medium()),
                  WindowLayout.expanded => SafeArea(child: _expanded()),
                  WindowLayout.large => SafeArea(child: _large()),
                  WindowLayout.wall => SafeArea(child: _wall()),
                },
          extendBody: true,
          // The keyboard needs the place of the bar.
          bottomNavigationBar:
              isWelcome ||
                  layout != WindowLayout.compact ||
                  MediaQuery.viewInsetsOf(context).bottom > 0
              ? null
              : HomeBar(
                  selected: _tab,
                  onSelected: _openTab,
                  starred: _store.favoriteTalkIds.length,
                ),
        ),
      ),
    );
  }
}
