import 'package:material_ui/material_ui.dart';

import '../../data/talk_times.dart';
import '../design/theme.dart';

/// `09:50-10:30`
class TimeRange extends StatelessWidget {
  const TimeRange(this.start, this.end, {super.key});

  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text('${clockLabel(start)}-${clockLabel(end)}', style: mono(12)),
  );
}

/// The start of a row of the programme.
class TimeChip extends StatelessWidget {
  const TimeChip(this.time, {super.key});
  final DateTime time;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      child: Text(clockLabel(time), style: mono(12)),
    ),
  );
}
