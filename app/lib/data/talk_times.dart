import 'package:conference_contract/conference_contract.dart';

/// Parses a conference local time.
///
/// It is read as UTC so that clocks on this device, which may be in another
/// country, never shift it. A value with its own offset is rejected.
DateTime parseWallClock(String value) => DateTime.parse('${value}Z');

/// The opposite of [parseWallClock], for example `2026-05-20T09:30`.
String formatWallClock(DateTime value) =>
    value.toIso8601String().substring(0, 16);

/// `09:30`
String clockLabel(DateTime time) => formatWallClock(time).substring(11);

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  ...['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'],
  ...['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
];

/// `Wed 20 May`
String dayLabel(DateTime day) =>
    '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';

DateTime dayOf(DateTime time) => DateTime.utc(time.year, time.month, time.day);

bool overlaps(DateTime startA, DateTime endA, DateTime startB, DateTime endB) =>
    startA.isBefore(endB) && startB.isBefore(endA);

extension TalkTimes on Talk {
  DateTime get startsAt => parseWallClock(start);
  DateTime get endsAt => parseWallClock(end);
}

extension CommitmentTimes on Commitment {
  DateTime get startsAt => parseWallClock(start);
  DateTime get endsAt => parseWallClock(end);
}
