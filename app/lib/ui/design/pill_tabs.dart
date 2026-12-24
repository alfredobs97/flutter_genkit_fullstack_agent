import 'package:material_ui/material_ui.dart';

import 'button_edge.dart';

/// One choice out of a few, as a pill with an outlined thumb.
class PillTabs<T> extends StatelessWidget {
  const PillTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
    this.isWide = false,
  });

  final Map<T, String> tabs;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Fills the width. Otherwise it is as wide as its labels.
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget tab(T value, String label) {
      final isSelected = value == selected;
      return Semantics(
        selected: isSelected,
        inMutuallyExclusiveGroup: true,
        child: TextButton(
          onPressed: () => onSelected(value),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            backgroundColor: isSelected ? colors.surfaceContainer : null,
            foregroundColor: isSelected
                ? colors.onSurface
                : colors.onSurfaceVariant,
            shape: const ButtonEdge(),
            side: isSelected
                ? BorderSide(color: colors.outline, width: 2)
                : null,
          ),
          child: Text(label, textAlign: TextAlign.center),
        ),
      );
    }

    return Material(
      color: colors.surfaceContainerHigh,
      shape: StadiumBorder(side: BorderSide(color: colors.outline, width: 2)),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: isWide ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final MapEntry(:key, :value) in tabs.entries)
              isWide ? Expanded(child: tab(key, value)) : tab(key, value),
          ],
        ),
      ),
    );
  }
}
