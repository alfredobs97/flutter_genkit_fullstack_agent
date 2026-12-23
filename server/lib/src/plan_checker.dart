import 'package:conference_contract/conference_contract.dart';

import 'local_time.dart';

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
  final busy = <({String label, DateTime start, DateTime end})>[];
  void add(String label, String start, String end) {
    final (from, to) = (parseLocalTime(start), parseLocalTime(end));
    if (from == null || to == null || !to.isAfter(from)) {
      problems.add('$label has no valid start and end ($start, $end).');
      return;
    }
    for (final other in busy) {
      // Ending exactly when the next one starts is fine.
      if (from.isBefore(other.end) && other.start.isBefore(to)) {
        problems.add('$label overlaps ${other.label}.');
      }
    }
    busy.add((label: label, start: from, end: to));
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
    } else {
      add('$id "${talk.title}"', talk.start, talk.end);
    }
  }

  final planned = [...busy];
  for (final Commitment(:title, :start, :end) in commitments) {
    // Two commitments may overlap each other: that is the person's business.
    busy
      ..clear()
      ..addAll(planned);
    add('Commitment "$title"', start, end);
  }
  return problems;
}
