final _localTime = RegExp(
  r'^(\d{4})-(\d\d)-(\d\d)T(\d\d):(\d\d)(:\d\d(\.\d+)?)?$',
);

/// Parses a conference local time such as `2026-05-20T09:30`, or returns null.
///
/// The result is marked as UTC only to compare times without daylight saving
/// surprises. [DateTime.parse] is not enough: it turns February 31 into March 3
/// and accepts offsets.
DateTime? parseLocalTime(String text) {
  final match = _localTime.firstMatch(text);
  if (match == null) return null;
  final [year, month, day, hour, minute] = [
    for (var i = 1; i <= 5; i++) int.parse(match[i]!),
  ];
  final time = DateTime.utc(year, month, day, hour, minute);
  final isReal =
      time.month == month &&
      time.day == day &&
      time.hour == hour &&
      time.minute == minute;
  return isReal ? time : null;
}
