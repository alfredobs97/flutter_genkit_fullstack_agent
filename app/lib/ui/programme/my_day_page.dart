import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../../data/conference_store.dart';
import '../../data/talk_times.dart';
import '../design/colors.dart';
import '../design/layout.dart';
import '../design/sticker.dart';
import '../design/theme.dart';
import 'commitment_dialog.dart';
import 'page_header.dart';
import 'programme_filters.dart';
import 'programme_row.dart';
import 'programme_selection.dart';
import 'room_colors.dart';
import 'talk_notes.dart';
import 'talk_tile.dart';

/// Favorites, commitments and the reasons of the plan in one timeline.
class MyDayPage extends StatelessWidget {
  const MyDayPage({
    super.key,
    required this.agents,
    required this.view,
    required this.onOpen,
    this.selectedId,
    this.actions = const [],
  });

  static const _minutesBefore = 10;

  final Agents agents;
  final ProgrammeSelection view;
  final ValueChanged<Talk> onOpen;
  final String? selectedId;
  final List<Widget> actions;

  ConferenceStore get _store => agents.store;

  Future<void> _remind(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final margin = snackBarMargin(context);
    final result = await _store.scheduleReminders(
      _store.favoriteTalkIds,
      minutesBefore: _minutesBefore,
    );
    final count = result.scheduled.length;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          margin: margin,
          content: Text(
            [
              if (count > 0)
                'We will remind you $_minutesBefore minutes before '
                    '${count == 1 ? '1 talk' : '$count talks'}.',
              ?result.problem,
            ].join(' '),
          ),
        ),
      );
  }

  Future<void> _addCommitment(BuildContext context) async {
    final commitment = await showDialog<Commitment>(
      context: context,
      builder: (_) =>
          CommitmentDialog(days: _store.days, initialDay: view.dayIn(_store)),
    );
    if (commitment != null) _store.addCommitment(commitment);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_store, view, agents.planner]),
    builder: (context, _) => _page(context),
  );

  Widget _page(BuildContext context) {
    if (_store.conference == null) return const SizedBox.shrink();
    final day = view.dayIn(_store);
    final reasons = {
      for (final planned in _store.plan?.talks ?? <PlannedTalk>[])
        planned.talkId: planned.reason,
    };
    final colorOf = roomColorsOf(_store);
    final tags = agentTags(agents);
    final entries = <(DateTime, Widget Function())>[
      for (final id in {..._store.favoriteTalkIds, ...reasons.keys})
        if (_store.talk(id) case final talk?)
          (
            talk.startsAt,
            () => TalkTile(
              store: _store,
              talk: talk,
              color: colorOf(talk.room),
              reason: reasons[id],
              tag: tags[id],
              selected: id == selectedId,
              onOpen: onOpen,
            ),
          ),
      for (final commitment in _store.commitments)
        (
          commitment.startsAt,
          () => _CommitmentTile(store: _store, commitment: commitment),
        ),
    ]..removeWhere((entry) => dayOf(entry.$1) != day);
    entries.sort((a, b) => a.$1.compareTo(b.$1));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: 'My Day', actions: actions),
        DayTabs(store: _store, view: view),
        const Divider(),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.builder(
                primary: false,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + 24,
                ),
                itemCount: entries.length + 1,
                itemBuilder: (context, index) => index == 0
                    ? _header(context, day, isEmpty: entries.isEmpty)
                    : entries[index - 1].$2(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context, DateTime day, {required bool isEmpty}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 20, 20),
            child: _DayBadge(_store, day),
          ),
          if (_store.plan case final plan?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 20, 16),
              child: Sticker(
                color: Pastel.mint,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text('The plan', style: lightTheme.textTheme.titleMedium),
                      Text(plan.summary),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 12, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (_store.favoriteTalkIds.isNotEmpty)
                  FilledButton.icon(
                    onPressed: () => _remind(context),
                    icon: const Icon(Icons.notifications_none),
                    label: const Text('Remind me'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _addCommitment(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add commitment'),
                ),
                if (_store.remindedTalkIds.isNotEmpty)
                  TextButton(
                    onPressed: _store.cancelReminders,
                    child: const Text('Turn reminders off'),
                  ),
              ],
            ),
          ),
          if (isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Nothing here yet. Star a talk, or ask the assistant to plan '
                'your day.',
              ),
            ),
        ],
      );
}

/// The badge of the conference, with what the day holds.
class _DayBadge extends StatelessWidget {
  const _DayBadge(this.store, this.day);

  final ConferenceStore store;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final starred = [
      for (final talk in store.talks)
        if (store.isFavorite(talk.id) && dayOf(talk.startsAt) == day) talk,
    ];
    final clashes = starred.where((it) => store.clashesWith(it).isNotEmpty);
    final reminders = starred.where(
      (it) => store.remindedTalkIds.contains(it.id),
    );
    return Column(
      children: [
        Badged(
          child: Sticker(
            color: Pastel.butter,
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    store.conference!.name,
                    style: lightTheme.textTheme.titleLarge,
                  ),
                  Text(dayLabel(day), style: mono(13)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          spacing: 12,
          children: [
            _Counter(starred.length, 'Saved', Pastel.sky, angle: -0.03),
            _Counter(clashes.length, 'Clashes', Pastel.salmon, angle: 0.02),
            _Counter(
              reminders.length,
              'Reminders',
              Pastel.periwinkle,
              angle: -0.02,
            ),
          ],
        ),
      ],
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter(this.count, this.label, this.color, {required this.angle});

  final int count;
  final String label;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Transform.rotate(
      angle: angle,
      child: Sticker(
        color: color,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            children: [
              Text('$count', style: lightTheme.textTheme.headlineMedium),
              FittedBox(
                child: Text(label, style: mono(12).copyWith(color: ink)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CommitmentTile extends StatelessWidget {
  const _CommitmentTile({required this.store, required this.commitment});

  final ConferenceStore store;
  final Commitment commitment;

  @override
  Widget build(BuildContext context) {
    return ProgrammeRow(
      start: commitment.startsAt,
      child: Sticker(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            spacing: 10,
            children: [
              const Icon(Icons.lock_clock),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      commitment.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Your commitment, until ${clockLabel(commitment.endsAt)}',
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove ${commitment.title}',
                icon: const Icon(Icons.close),
                onPressed: () => store.removeCommitment(commitment),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
