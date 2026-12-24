import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/talk_times.dart';

/// Returns a new [Commitment], or null when dismissed.
class CommitmentDialog extends StatefulWidget {
  const CommitmentDialog({
    super.key,
    required this.days,
    required this.initialDay,
  });

  final List<DateTime> days;
  final DateTime initialDay;

  @override
  State<CommitmentDialog> createState() => _CommitmentDialogState();
}

class _CommitmentDialogState extends State<CommitmentDialog> {
  final _title = TextEditingController();
  late DateTime _day = widget.initialDay;
  var _start = const TimeOfDay(hour: 15, minute: 30);
  var _end = const TimeOfDay(hour: 17, minute: 0);

  bool get _valid => _title.text.trim().isNotEmpty && _start.isBefore(_end);

  Future<void> _pick(TimeOfDay initial, ValueChanged<TimeOfDay> apply) async {
    final time = await showTimePicker(context: context, initialTime: initial);
    if (time != null && mounted) setState(() => apply(time));
  }

  String _at(TimeOfDay time) => formatWallClock(
    _day.add(Duration(hours: time.hour, minutes: time.minute)),
  );

  void _save() {
    if (!_valid) return;
    Navigator.pop(
      context,
      Commitment(title: _title.text.trim(), start: _at(_start), end: _at(_end)),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Add commitment'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              labelText: 'What',
              hintText: 'Train home',
            ),
          ),
          if (widget.days.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: DropdownButton<DateTime>(
                isExpanded: true,
                value: _day,
                onChanged: (day) => setState(() => _day = day ?? _day),
                items: [
                  for (final day in widget.days)
                    DropdownMenuItem(value: day, child: Text(dayLabel(day))),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _pick(_start, (time) => _start = time),
                child: Text('From ${_at(_start).substring(11)}'),
              ),
              OutlinedButton(
                onPressed: () => _pick(_end, (time) => _end = time),
                child: Text('To ${_at(_end).substring(11)}'),
              ),
            ],
          ),
          if (!_start.isBefore(_end))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'It must end after it starts.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _valid ? _save : null,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
