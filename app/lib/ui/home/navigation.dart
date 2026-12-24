import 'package:material_ui/material_ui.dart';

import '../design/button_edge.dart';
import '../design/colors.dart';
import '../design/pill_tabs.dart';
import '../design/sticker.dart';

enum HomeTab {
  agenda('Agenda', Icons.calendar_today_outlined),
  assistant('Assistant', Icons.auto_awesome),
  myDay('My Day', Icons.star_border);

  const HomeTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Floats over the page on a phone, with the assistant in the middle.
class HomeBar extends StatelessWidget {
  const HomeBar({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.starred,
  });

  final HomeTab selected;
  final ValueChanged<HomeTab> onSelected;

  /// How many talks are in My Day.
  final int starred;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 30, right: 4, bottom: 4),
            child: Sticker(
              radius: 36,
              child: SizedBox(
                height: 70,
                child: Row(
                  children: [
                    Expanded(child: _item(context, HomeTab.agenda)),
                    const SizedBox(width: 92),
                    Expanded(child: _item(context, HomeTab.myDay)),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 92, child: _item(context, HomeTab.assistant)),
        ],
      ),
    ),
  );

  Widget _item(BuildContext context, HomeTab tab) {
    final colors = Theme.of(context).colorScheme;
    final isSelected = tab == selected;
    final isBig = tab == HomeTab.assistant;
    final outline = BorderSide(color: colors.outline, width: 2);
    return Semantics(
      button: true,
      selected: isSelected,
      label: tab == HomeTab.myDay && starred > 0
          ? '${tab.label}, $starred starred'
          : tab.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => onSelected(tab),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: tab == HomeTab.myDay && starred > 0,
              label: Text('$starred'),
              backgroundColor: Pastel.salmon,
              textColor: ink,
              child: Container(
                width: isBig ? 68 : 60,
                height: isBig ? 68 : 34,
                decoration: ShapeDecoration(
                  color: isBig
                      ? Pastel.amber
                      : isSelected
                      ? Pastel.butter
                      : null,
                  shape: isBig || isSelected
                      ? ButtonEdge(side: outline, sunk: !isBig, maxRadius: 34)
                      : const StadiumBorder(),
                ),
                child: Icon(
                  tab.icon,
                  size: isBig ? 32 : 22,
                  color: isBig || isSelected ? ink : colors.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              tab.label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: isSelected ? null : colors.onSurfaceVariant,
              ),
            ),
            if (isBig) const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// Beside the page in wider windows.
class HomeRail extends StatelessWidget {
  const HomeRail({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.actions,
    required this.withAssistant,
    this.isSlim = false,
  });

  final HomeTab selected;
  final ValueChanged<HomeTab> onSelected;
  final List<Widget> actions;

  /// False when the assistant has a pane of its own.
  final bool withAssistant;

  /// Without labels, for a window with little height.
  final bool isSlim;

  @override
  Widget build(BuildContext context) {
    final tabs = withAssistant
        ? HomeTab.values
        : const [HomeTab.agenda, HomeTab.myDay];
    return NavigationRail(
      labelType: isSlim
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      scrollable: true,
      minWidth: isSlim ? 64 : 80,
      selectedIndex: tabs.contains(selected) ? tabs.indexOf(selected) : 0,
      onDestinationSelected: (index) => onSelected(tabs[index]),
      trailingAtBottom: !isSlim,
      trailing: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(spacing: 6, children: actions),
      ),
      destinations: [
        for (final tab in tabs)
          NavigationRailDestination(
            icon: Icon(tab.icon),
            label: Text(tab.label),
          ),
      ],
    );
  }
}

/// On a foldable, which has neither a bar nor a rail.
class PageTabs extends StatelessWidget {
  const PageTabs({super.key, required this.selected, required this.onSelected});

  final HomeTab selected;
  final ValueChanged<HomeTab> onSelected;

  @override
  Widget build(BuildContext context) => PillTabs(
    isWide: true,
    tabs: {
      for (final tab in [HomeTab.agenda, HomeTab.myDay]) tab: tab.label,
    },
    selected: selected == HomeTab.myDay ? HomeTab.myDay : HomeTab.agenda,
    onSelected: onSelected,
  );
}
