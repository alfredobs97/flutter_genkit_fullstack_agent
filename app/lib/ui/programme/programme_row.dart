import 'package:material_ui/material_ui.dart';

import '../design/layout.dart';
import '../design/sticker.dart';
import 'time_labels.dart';

/// One line of a list: when it starts, and a sticker.
class ProgrammeRow extends StatelessWidget {
  const ProgrammeRow({
    super.key,
    required this.start,
    required this.child,
    this.showTime = true,
  });

  final DateTime start;
  final Widget child;

  /// Parallel talks only print the time once.
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final scale = labelScaleOf(context);
    final time = showTime ? TimeChip(start) : null;
    return CustomPaint(
      painter: showTime
          ? DashedTop(Theme.of(context).colorScheme.surfaceContainerHigh)
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
        // Very large text needs the whole width, so the time goes above it.
        child: scale > 1.4
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  if (time != null)
                    Align(alignment: Alignment.centerLeft, child: time),
                  child,
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 56 * scale,
                    child: Align(alignment: Alignment.topLeft, child: time),
                  ),
                  Expanded(child: child),
                ],
              ),
      ),
    );
  }
}
