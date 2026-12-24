import 'package:conference_contract/conference_contract.dart';

import '../local_time.dart';

typedef _Slot = ({String label, DateTime start, DateTime end});

/// Returns why [talks] can't be a plan for one person, or an empty list.
///
/// A model is good at taste and bad at arithmetic, so clashes are checked here.
/// The messages are written for the model, which reads them and tries again.
List<String> findPlanProblems(
  Conference conference,
  List<PlannedTalk> talks, {
  List<Commitment> commitments = const [],
}) {
  if (talks.isEmpty) return ['The plan has no talks.'];

  final problems = <String>[];

  /// Reads a time slot, or notes why it is not valid.
  _Slot? readSlot(String label, String start, String end) {
    final (from, to) = (parseLocalTime(start), parseLocalTime(end));
    if (from == null || to == null || !to.isAfter(from)) {
      problems.add('$label has no valid start and end ($start, $end).');
      return null;
    }
    return (label: label, start: from, end: to);
  }

  final planned = <_Slot>[];
  void checkClashes(_Slot slot) {
    for (final other in planned) {
      // Ending exactly when the next one starts is fine.
      if (slot.start.isBefore(other.end) && other.start.isBefore(slot.end)) {
        problems.add('${slot.label} overlaps ${other.label}.');
      }
    }
  }

  final byId = {for (final talk in conference.talks) talk.id: talk};
  final seen = <String>{};
  for (final PlannedTalk(talkId: id) in talks) {
    final talk = byId[id];
    if (!seen.add(id)) {
      problems.add('Talk $id is in the plan twice.');
    } else if (talk == null) {
      problems.add('Talk $id does not exist. Use ids from getAgenda.');
    } else if (talk.isBreak) {
      problems.add('$id "${talk.title}" is a break, not a talk to choose.');
    } else if (readSlot('$id "${talk.title}"', talk.start, talk.end)
        case final slot?) {
      checkClashes(slot);
      planned.add(slot);
    }
  }

  // Two commitments may overlap each other: that is the person's business.
  for (final Commitment(:title, :start, :end) in commitments) {
    if (readSlot('Commitment "$title"', start, end) case final slot?) {
      checkClashes(slot);
    }
  }
  return problems;
}
