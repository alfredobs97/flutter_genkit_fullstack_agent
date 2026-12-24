import 'package:material_ui/material_ui.dart';

import '../../data/conference_store.dart';
import '../../data/talk_times.dart';
import '../design/pill_tabs.dart';
import 'programme_selection.dart';
import 'room_colors.dart';

/// A menu, because big conferences have dozens of rooms.
class RoomFilter extends StatelessWidget {
  const RoomFilter({super.key, required this.store, required this.view});

  final ConferenceStore store;
  final ProgrammeSelection view;

  @override
  Widget build(BuildContext context) {
    final rooms = roomsOf(store);
    if (rooms.length < 2) return const SizedBox.shrink();
    return MenuAnchor(
      menuChildren: [
        for (final room in [null, ...rooms])
          MenuItemButton(
            onPressed: () => view.update(() => view.room = room),
            child: Text(room ?? 'All rooms'),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: 'Filter by room',
        child: OutlinedButton(
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: Text(
              view.room ?? 'Room',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

/// Only for conferences of several days.
class DayTabs extends StatelessWidget {
  const DayTabs({super.key, required this.store, required this.view});

  final ConferenceStore store;
  final ProgrammeSelection view;

  @override
  Widget build(BuildContext context) {
    final days = store.days;
    if (days.length < 2) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: PillTabs(
        tabs: {for (final day in days) day: dayLabel(day)},
        selected: view.dayIn(store),
        onSelected: view.showDay,
      ),
    );
  }
}
