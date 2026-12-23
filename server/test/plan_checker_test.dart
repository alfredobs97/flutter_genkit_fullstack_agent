import 'package:conference_contract/conference_contract.dart';
import 'package:conference_server/conference_server.dart';
import 'package:test/test.dart';

import 'support/test_conference.dart';

void main() {
  final conference = testConference();
  String id(String title) =>
      conference.talks.firstWhere((t) => t.title.startsWith(title)).id;
  List<String> check(
    List<String> ids, [
    List<Commitment> commitments = const [],
  ]) => findPlanProblems(conference, [
    for (final id in ids) PlannedTalk(talkId: id, reason: 'x'),
  ], commitments: commitments);

  test('accepts talks that follow each other', () {
    expect(
      check([id('Opening'), id('Agents on the phone'), id('Late')]),
      isEmpty,
    );
  });

  test('explains every problem at once', () {
    final problems = check([
      id('Opening'),
      id('Opening'),
      'nope',
      id('Coffee'),
      id('Agents on the phone'),
      id('Workshop'),
    ]);
    expect(problems, hasLength(4));
    expect(
      problems,
      containsAll([
        contains('twice'),
        contains('nope does not exist'),
        contains('is a break'),
        allOf(contains('Workshop'), contains('overlaps'), contains('phone')),
      ]),
    );
  });

  test('respects commitments, but not clashes between them', () {
    Commitment busy(String title, String start, String end) => Commitment(
      title: title,
      start: '2026-05-20T$start',
      end: '2026-05-20T$end',
    );
    final late = id('Late');
    expect(
      check([late], [busy('Train', '15:30', '23:00')]).single,
      allOf(contains('Train'), contains('Late talk')),
    );
    expect(
      check([late], [busy('A', '16:00', '17:00'), busy('B', '16:30', '17:30')]),
      isEmpty,
    );
    expect(
      check([late], [busy('Bad', '25:00', '26:00')]).single,
      contains('Bad'),
    );
  });

  test('an empty plan is not a plan', () => expect(check([]), hasLength(1)));

  test('parses only real local times', () {
    expect(
      parseLocalTime('2026-05-20T09:30'),
      DateTime.utc(2026, 5, 20, 9, 30),
    );
    expect(parseLocalTime('2026-05-20T09:30:00.000'), isNotNull);
    for (final bad in [
      '2026-02-31T09:30',
      '2026-05-20T24:30',
      '2026-05-20T09:30Z',
      '2026-05-20T09:30+02:00',
      '09:30',
    ]) {
      expect(parseLocalTime(bad), isNull, reason: bad);
    }
  });
}
