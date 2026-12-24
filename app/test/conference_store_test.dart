import 'dart:async';
import 'dart:convert';

import 'package:conference_contract/conference_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanyard/data/conference_store.dart';
import 'package:lanyard/data/reminders.dart';
import 'package:lanyard/ui/import/import_form.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/test_conference.dart';

void main() {
  final train = Commitment(
    title: 'Train',
    start: '2026-05-20T15:30',
    end: '2026-05-20T17:00',
  );

  test('everything survives a restart', () async {
    final store = await createStore();
    final plan = DayPlan(
      summary: 'Agents',
      talks: [PlannedTalk(talkId: 't3', reason: 'Beginner')],
    );
    store
      ..setPlan(plan)
      ..setAboutMe(' into AI ')
      ..addCommitment(train)
      ..updateFavorites(add: ['t3']);
    await store.scheduleReminders(['t3'], minutesBefore: 10);
    await settle();

    final restored = await createStore(open: false, keepStorage: true);
    expect(restored.conference!.toJson(), conference.toJson());
    expect(restored.plan!.toJson(), plan.toJson());
    expect(restored.aboutMe, 'into AI');
    expect(restored.commitments.single.toJson(), train.toJson());
    expect(restored.favoriteTalkIds, {'t3'});
    expect(restored.remindedTalkIds, {'t3'});
  });

  test('finds clashes with favorites and commitments', () async {
    final store = await createStore();
    store
      ..updateFavorites(add: ['t3', 't4', 't6', 't16'])
      ..addCommitment(train);

    // t6 starts ten minutes after t3 ends.
    expect(store.clashesWith(store.talk('t3')!), ['Slivers Without Tears']);
    expect(store.clashesWith(store.talk('t6')!), isEmpty);
    expect(store.clashesWith(store.talk('t16')!), ['Train']);
  });

  test('reports unknown ids and undoes only its own change', () async {
    final store = await createStore();
    store.updateFavorites(add: ['t2', 't4']);
    final change = store.updateFavorites(add: ['t3', 'nope'], remove: ['t4']);
    expect(change.unknown, {'nope'});
    store.updateFavorites(add: ['t6']);

    store.undoFavorites(change);
    store.undoFavorites(change);
    expect(store.favoriteTalkIds, {'t2', 't4', 't6'});
  });

  test('a break cannot be starred', () async {
    final store = await createStore();
    final coffee = store.talks.firstWhere((talk) => talk.isBreak).id;
    final change = store.updateFavorites(add: [coffee, 't3']);
    expect(change.unknown, {coffee});
    expect(store.favoriteTalkIds, {'t3'});
  });

  test('only shows commitments on the days of the conference', () async {
    final store = await createStore();
    store
      ..addCommitment(train)
      ..addCommitment(
        Commitment(
          title: 'Dentist',
          start: '2026-06-20T09:00',
          end: '2026-06-20T10:00',
        ),
      );
    expect(store.commitments.single.title, 'Train');
  });

  test('a new room or time zone makes it another agenda', () async {
    final reminders = FakeReminders();
    final store = await createStore(reminders: reminders, open: false)
      ..openConference(withRooms(conference, (talk) => talk.room));
    await store.scheduleReminders(['t3'], minutesBefore: 10);
    final moved = withRooms(conference, (_) => 'Elsewhere');
    expect(store.openConference(moved), isTrue);
    await settle();
    expect(reminders.scheduled, isEmpty);

    final elsewhere = Conference(
      name: moved.name,
      sourceUrl: moved.sourceUrl,
      timeZone: 'America/New_York',
      talks: moved.talks,
    );
    expect(store.openConference(elsewhere), isTrue);
    expect(store.openConference(elsewhere), isFalse);
  });

  for (final (name, damage) in <(String, Map<String, Object?>)>[
    (
      'commitment',
      {
        'commitments': [
          {'title': 'x', 'start': 'soon', 'end': 'later'},
        ],
      },
    ),
    (
      'plan',
      {
        'plan': {'summary': 'x'},
      },
    ),
    (
      'talk',
      {
        'conference': {
          'name': 'x',
          'sourceUrl': '',
          'talks': [
            {
              'id': 't1',
              'start': '2026-05-20T09:00',
              'end': '2026-05-20T10:00',
            },
          ],
        },
      },
    ),
  ]) {
    test('ignores saved data with a damaged $name', () async {
      final store = await createStore();
      store
        ..setAboutMe('AI')
        ..addCommitment(train);
      await settle();
      final saved = (await SharedPreferences.getInstance()).getString(
        'lanyard',
      );
      SharedPreferences.setMockInitialValues({
        'lanyard': jsonEncode({...jsonDecode(saved!) as Map, ...damage}),
      });
      final restored = await createStore(open: false, keepStorage: true);
      expect(restored.conference, isNull);
      expect(restored.commitments, isEmpty);
    });
  }

  test('another conference clears favorites, plan and reminders', () async {
    final reminders = FakeReminders();
    final store = await createStore(reminders: reminders);
    store.setPlan(DayPlan(summary: 'Old', talks: []));
    final change = store.updateFavorites(add: ['t3']);
    await store.scheduleReminders(['t3'], minutesBefore: 10);
    expect(reminders.scheduled, hasLength(1));

    expect(store.openConference(conference), isFalse);
    expect(store.plan, isNotNull);
    expect(store.favoriteTalkIds, {'t3'});

    expect(store.openConference(testConference(DateTime(2027))), isTrue);
    await settle();
    expect(store.plan, isNull);
    expect(store.favoriteTalkIds, isEmpty);
    expect(store.remindedTalkIds, isEmpty);
    expect(store.canUndo(change), isFalse);
    expect(reminders.scheduled, isEmpty);
  });

  test('an unreadable conference leaves the current one alone', () async {
    final store = await createStore();
    store.updateFavorites(add: ['t3']);
    final broken = Conference(
      name: 'Broken',
      sourceUrl: '',
      talks: [
        Talk(
          id: 't1',
          title: 'When?',
          speakers: [],
          start: 'morning',
          end: 'noon',
          isBreak: false,
        ),
      ],
    );
    expect(() => store.openConference(broken), throwsFormatException);
    expect(store.conference!.name, 'Widget Days');
    expect(store.favoriteTalkIds, {'t3'});
  });

  group('reminders', () {
    test('use the time zone of the conference', () async {
      final reminders = FakeReminders();
      final store = await createStore(reminders: reminders);
      final result = await store.scheduleReminders(['t3'], minutesBefore: 10);
      expect(result.scheduled, ['t3']);
      expect(result.problem, isNull);
      // 09:50 in Madrid is 07:50 UTC in May.
      expect(
        reminders.scheduled.values.single.toUtc(),
        DateTime.utc(2026, 5, 20, 7, 40),
      );
    });

    test('explain past and unknown talks', () async {
      final store = await createStore();
      store.openConference(testConference(DateTime(2026, 5, 18)));
      final result = await store.scheduleReminders([
        't3',
        'nope',
      ], minutesBefore: 10);
      expect(result.scheduled, isEmpty);
      expect(result.problem, contains('too late'));
      expect(result.problem, contains('"nope" is not in the agenda'));
    });

    test('explain a denied permission and a failing plugin', () async {
      final reminders = FakeReminders()
        ..unavailable = const RemindersUnavailable('Turned off.');
      final store = await createStore(reminders: reminders);
      var result = await store.scheduleReminders(['t3'], minutesBefore: 10);
      expect(result.scheduled, isEmpty);
      expect(result.problem, 'Turned off.');

      reminders
        ..unavailable = null
        ..failure = StateError('boom');
      result = await store.scheduleReminders(['t3'], minutesBefore: 10);
      expect(result.problem, contains('boom'));
      expect(store.remindedTalkIds, isEmpty);
    });

    test('go away with the star', () async {
      final reminders = FakeReminders();
      final store = await createStore(reminders: reminders);
      store.updateFavorites(add: ['t3']);
      await store.scheduleReminders(['t3'], minutesBefore: 10);
      final change = store.updateFavorites(remove: ['t3']);
      await settle();
      expect(reminders.scheduled, isEmpty);
      expect(change.removedReminder, isTrue);
    });

    for (final (name, change) in <(String, void Function(ConferenceStore))>[
      ('the star goes', (store) => store.updateFavorites(remove: ['t3'])),
      (
        'another conference opens',
        (store) => store.openConference(testConference(DateTime(2026, 6))),
      ),
    ]) {
      test('are taken back when $name while scheduling', () async {
        final gate = Completer<void>();
        final reminders = FakeReminders()..gate = gate;
        final store = await createStore(reminders: reminders);
        store.updateFavorites(add: ['t3', 't6']);
        final result = store.scheduleReminders(['t3'], minutesBefore: 10);
        await settle();
        change(store);
        gate.complete();
        expect((await result).scheduled, isEmpty);
        expect((await result).problem, contains('changed in the meantime'));
        expect(reminders.scheduled, isEmpty);
        expect(store.remindedTalkIds, isEmpty);
      });
    }

    test('do not start for a conference that is gone', () async {
      final reminders = FakeReminders();
      final store = await createStore(reminders: reminders);
      final result = store.scheduleReminders(['t3', 't6'], minutesBefore: 10);
      store.openConference(testConference(DateTime(2026, 6)));
      expect((await result).scheduled, isEmpty);
      expect(reminders.requests, 0);
    });
  });

  test('accepts addresses the way people type them', () {
    expect(
      normalizeUrl(' flutterconf.es/2025 '),
      'https://flutterconf.es/2025',
    );
    expect(normalizeUrl('localhost:8080/sample'), startsWith('http://local'));
    expect(normalizeUrl('ftp://a.b'), isNull);
    expect(normalizeUrl('hello'), isNull);
  });
}
