import 'package:material_ui/material_ui.dart';

import '../design/colors.dart';
import '../design/sticker.dart';

/// Title, tools and actions in one line. On a phone the [tools] wait behind a
/// search button.
class PageHeader extends StatefulWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.tools = const [],
    this.toolsInUse = false,
    this.actions = const [],
  });

  final String title;
  final List<Widget> tools;
  final List<Widget> actions;

  /// Whether a tool hides something. Then the [tools] start open.
  final bool toolsInUse;

  @override
  State<PageHeader> createState() => _PageHeaderState();
}

class _PageHeaderState extends State<PageHeader> {
  bool? _choice;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final PageHeader(:title, :tools, :actions) = widget;
      final showTools = _choice ?? widget.toolsInUse;
      final hasRoom = box.maxWidth >= 600;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        child: Column(
          spacing: 8,
          children: [
            Row(
              spacing: 6,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    // It is big already, and shares the line with buttons.
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 2,
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                ),
                if (hasRoom && tools.isNotEmpty)
                  Expanded(child: Row(spacing: 8, children: tools)),
                if (!hasRoom && tools.isNotEmpty)
                  RoundButton(
                    tooltip: showTools ? 'Hide search' : 'Search and filter',
                    icon: showTools ? Icons.expand_less : Icons.search,
                    color: widget.toolsInUse ? Pastel.amber : null,
                    onPressed: () => setState(() => _choice = !showTools),
                  ),
                ...actions,
              ],
            ),
            if (!hasRoom && showTools) Row(spacing: 8, children: tools),
          ],
        ),
      );
    },
  );
}
