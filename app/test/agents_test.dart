import 'dart:async';

import 'package:conference_contract/conference_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lanyard/agent/activity_log.dart';
import 'package:lanyard/agent/agent_runner.dart';
import 'package:lanyard/agent/agents.dart';
import 'package:lanyard/agent/chat_items.dart';
import 'package:lanyard/data/conference_store.dart';

import 'support/fakes.dart';
import 'support/test_conference.dart';

const readMyDay = (DeviceTools.readMyDay, <String, dynamic>{});
ToolCall favorites(List<String> add) =>
    (DeviceTools.updateFavorites, {'add': add, 'remove': <String>[]});
const ask = (
  DeviceTools.askUser,
  {
    'question': 'Which one?',
    'options': ['A', 'B'],
  },
);
const remind = (
  DeviceTools.scheduleReminders,
  {
    'talkIds': ['t3'],
    'minutesBefore': 10,
  },
);
const done = Reply(text: 'All done');

final other = testConference(DateTime(2026, 6, 1));
final imported = Reply(
  text: 'Found 18 sessions',
  server: [
    ('fetchPage', {'url': 'https://a.b/schedule'}, {'title': 'Schedule'}),
  ],
  state: ImporterState(conference: other).toJson(),
);

void main() {
  late ConferenceStore store;
  late FakeServer server;
  late Agents agents;

  Future<void> start(List<Reply> replies, {ConferenceStore? on}) async {
    store = on ?? await createStore();
    server = FakeServer(replies);
    agents = createAgents(store, server);
    addTearDown(agents.dispose);
  }

  Iterable<String> said(AgentRunner<Object?> agent) =>
      agent.items.whereType<AgentMessage>().map((m) => m.text);

  T last<T extends ChatItem>() => agents.planner.items.whereType<T>().last;

  group('planner', () {
    test('answers several interrupts of one response together', () async {
      await start([
        Reply(
          text: 'Let me look',
          device: [
            readMyDay,
            favorites(['t3', 'nope']),
          ],
        ),
        done,
      ]);
      store.setAboutMe('into AI');
      await agents.planner.send('Plan my day');

      expect(server.requests, hasLength(2));
      final outputs = server.toolOutputs(1);
      expect(outputs[DeviceTools.readMyDay]['aboutMe'], 'into AI');
      expect(outputs[DeviceTools.updateFavorites], {
        'favoriteTalkIds': ['t3'],
        'unknownIds': ['nope'],
      });
      expect(store.isFavorite('t3'), isTrue);
      expect(agents.planner.busy, isFalse);
      expect(agents.planner.error, isNull);
      expect(said(agents.planner), ['Let me look', 'All done']);

      store.undoFavorites(last<FavoritesUpdate>().change);
      expect(store.isFavorite('t3'), isFalse);
    });

    test('waits for an answer, and counts only the first tap', () async {
      await start([
        const Reply(device: [ask]),
        done,
      ]);
      final run = agents.planner.send('Plan');
      await settle();
      last<Question>()
        ..reply('A')
        ..reply('B');
      await run;
      expect(server.toolOutputs(1)[DeviceTools.askUser], {'answer': 'A'});
    });

    test('a skipped question has no answer', () async {
      await start([
        const Reply(device: [ask]),
        done,
      ]);
      final run = agents.planner.send('Plan');
      await settle();
      last<Question>().reply(null);
      await run;
      expect(server.toolOutputs(1)[DeviceTools.askUser], isEmpty);
    });

    test('reminders need a yes', () async {
      final reminders = FakeReminders();
      await start([
        const Reply(device: [remind]),
        const Reply(device: [remind]),
        done,
      ], on: await createStore(reminders: reminders));
      final run = agents.planner.send('Remind me');
      await settle();
      last<ReminderApproval>().reply(false);
      await settle();
      expect(reminders.scheduled, isEmpty);
      expect(
        server.toolOutputs(1)[DeviceTools.scheduleReminders]['approved'],
        isFalse,
      );

      last<ReminderApproval>().reply(true);
      await run;
      expect(reminders.scheduled, hasLength(1));
      expect(server.toolOutputs(2)[DeviceTools.scheduleReminders], {
        'approved': true,
        'scheduledTalkIds': ['t3'],
      });
    });

    test('text and plan survive a stream that loses its chunks', () async {
      final plan = DayPlan(
        summary: 'Agents',
        talks: [PlannedTalk(talkId: 't3', reason: 'Beginner')],
      );
      await start([
        Reply(
          text: 'Here is a plan',
          device: [readMyDay],
          state: PlannerState(conference: conference, plan: plan).toJson(),
          staleState: PlannerState(conference: conference).toJson(),
          loseChunks: true,
        ),
        const Reply(text: 'All done', loseChunks: true),
      ]);
      await agents.planner.send('Plan');

      expect(said(agents.planner), ['Here is a plan', 'All done']);
      expect(store.plan!.toJson(), plan.toJson());
      expect(agents.planner.items.whereType<PlanReady>(), hasLength(1));
      // The answer went back on top of the state of the response.
      final resumed = server.requests[1]['init']['state'];
      expect(resumed['custom']['plan'], plan.toJson());
    });

    test('remembers the conversation, the server does not', () async {
      await start([done]);
      await agents.planner.send('One');
      await agents.planner.send('Two');
      final state = server.requests[1]['init']['state'];
      expect(state['custom']['conference'], conference.toJson());
      expect(state['messages'], hasLength(2));
    });

    test('an agent that goes in circles is stopped', () async {
      await start([
        const Reply(device: [readMyDay]),
      ]);
      await agents.planner.send('Plan');
      expect(server.requests, hasLength(AgentRunner.maxRounds + 1));
      expect(agents.planner.error, contains('more than 10 times'));
      expect(agents.planner.busy, isFalse);
    });

    test('an unknown tool and invalid input fail visibly', () async {
      await start([
        const Reply(device: [('openPodBayDoors', {})]),
        const Reply(
          device: [
            (
              DeviceTools.scheduleReminders,
              {
                'talkIds': ['t3'],
                'minutesBefore': 900,
              },
            ),
          ],
        ),
      ]);
      await agents.planner.send('Hi');
      expect(agents.planner.error, contains('openPodBayDoors'));
      await agents.planner.send('Hi');
      expect(agents.planner.error, contains('invalid input'));
    });

    test('an unreachable server explains how to start it', () async {
      store = await createStore();
      agents = Agents(
        store,
        serverUrl: 'http://localhost:8080',
        client: MockClient((_) => throw http.ClientException('refused')),
      );
      addTearDown(agents.dispose);
      await agents.planner.send('Hi');
      expect(
        agents.planner.error,
        contains('fvm dart run server/bin/server.dart --demo'),
      );
      expect(agents.planner.busy, isFalse);
    });

    test('stopping frees the screen while a question is open', () async {
      await start([
        const Reply(device: [ask]),
        done,
      ]);
      final run = agents.planner.send('Plan');
      await settle();
      agents.planner.stop();
      expect(agents.planner.busy, isFalse);
      await run;
      expect(last<Question>().cancelled, isTrue);
      expect(server.requests, hasLength(1));

      await agents.planner.send('Again');
      expect(said(agents.planner), ['All done']);
    });

    test('sends one message at a time', () async {
      await start([done]);
      server.gate = Completer();
      final run = agents.planner.send('One');
      await agents.planner.send('Two');
      server.gate!.complete();
      await run;
      expect(server.requests, hasLength(1));
      expect(agents.planner.items.whereType<UserMessage>(), hasLength(1));
    });

    testWidgets('gives up on a silent server', (tester) async {
      await start([done]);
      server.gate = Completer();
      unawaited(agents.planner.send('Hi'));
      await tester.pump(AgentRunner.silenceLimit - const Duration(seconds: 1));
      expect(agents.planner.busy, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(agents.planner.busy, isFalse);
      expect(agents.planner.error, contains('stopped answering'));
    });

    test('an answer that was cut short is an error', () async {
      await start([const Reply(text: 'Half of', finishReason: 'length')]);
      await agents.planner.send('Hi');
      expect(agents.planner.error, contains('stopped early (length)'));
    });

    test('marks a message that the agent does not remember', () async {
      await start([const Reply(failure: 'Broken'), done]);
      await agents.planner.send('Hi');
      expect(last<UserMessage>().forgotten, isTrue);
      await agents.planner.retry();
      expect(last<UserMessage>().forgotten, isFalse);
      expect(server.requests[1]['init']['state']['messages'] ?? [], isEmpty);

      await agents.planner.send('Again');
      agents.planner.stop();
      expect(last<UserMessage>().forgotten, isFalse);
    });

    test('ignores a response once stopped', () async {
      final plan = DayPlan(summary: 'Late', talks: []);
      await start([
        Reply(
          text: 'Late',
          state: PlannerState(conference: conference, plan: plan).toJson(),
        ),
      ]);
      void stopAtTheEnd() {
        if (said(agents.planner).contains('Late')) agents.planner.stop();
      }

      agents.planner.addListener(stopAtTheEnd);
      await agents.planner.send('Plan');
      expect(store.plan, isNull);
      expect(last<UserMessage>().forgotten, isTrue);
    });

    test('does not resume when stopped during a device tool', () async {
      final reminders = FakeReminders()..gate = Completer();
      await start([
        const Reply(device: [remind]),
        done,
      ], on: await createStore(reminders: reminders));
      final run = agents.planner.send('Remind me');
      await settle();
      last<ReminderApproval>().reply(true);
      await settle();
      agents.planner.stop();
      reminders.gate!.complete();
      await run;
      expect(server.requests, hasLength(1));
    });

    test('closing the app while a question is open is quiet', () async {
      store = await createStore();
      agents = createAgents(
        store,
        FakeServer([
          const Reply(device: [ask]),
        ]),
      );
      final run = agents.planner.send('Plan');
      await settle();
      agents.dispose();
      await run;
    });
  });

  group('importer', () {
    test('hands the conference to a fresh planner', () async {
      await start([imported, done], on: await createStore(open: false));
      await agents.importFrom('https://a.b');
      expect(store.conference, isNull);
      agents.openConference(agents.review.value!);
      expect(store.conference!.toJson(), other.toJson());
      await agents.planner.send('Plan my day');

      expect(server.paths, [importerAgentPath, plannerAgentPath]);
      // Nothing personal goes in, and only the conference comes out.
      expect(server.requests[0]['init']['state']['custom'], isEmpty);
      final state = server.requests[1]['init']['state'];
      expect(state['custom'], {'conference': other.toJson()});
      expect(state['messages'] ?? [], isEmpty);

      final fetch = agents.log.entries.singleWhere(
        (entry) => entry.title == 'fetchPage',
      );
      expect((fetch.agent, fetch.actor), ('importer', Actor.server));
      expect(fetch.output, {'title': 'Schedule'});
    });

    test('asks before replacing a conference', () async {
      await start([done, imported]);
      store.updateFavorites(add: ['t3']);
      await agents.planner.send('Hi');
      await agents.importFrom('https://a.b');

      expect(store.conference!.toJson(), conference.toJson());
      expect(agents.planner.items, isNotEmpty);
      expect(agents.review.value!.talks, hasLength(18));

      agents.openConference(agents.review.value!);
      expect(store.conference!.toJson(), other.toJson());
      expect(store.favoriteTalkIds, isEmpty);
      expect(agents.planner.items, isEmpty);
      expect(agents.importer.items, isEmpty);
      expect(agents.review.value, isNull);
    });

    test('stores nothing while the agenda is still growing', () async {
      final talks = other.talks;
      Conference firstTalks(int count) => Conference(
        name: other.name,
        sourceUrl: other.sourceUrl,
        talks: talks.take(count).toList(),
      );
      await start([
        Reply(
          device: [ask],
          state: ImporterState(conference: firstTalks(5)).toJson(),
        ),
        imported,
        imported,
      ]);
      store.updateFavorites(add: ['t3']);
      final run = agents.importFrom('https://a.b');
      await settle();
      expect(agents.importer.preview!.conference!.talks, hasLength(5));
      expect(agents.review.value, isNull);
      expect(store.favoriteTalkIds, {'t3'});

      agents.importer.items.whereType<Question>().single.reply('A');
      await run;
      expect(agents.review.value!.talks, hasLength(18));
      expect(store.conference!.toJson(), conference.toJson());

      // The next import knows nothing about this one.
      await agents.importFrom('https://c.d');
      final state = server.requests.last['init']['state'];
      expect(state['custom'], isEmpty);
      expect(state['messages'] ?? [], isEmpty);
    });

    test('may ask the person, but never read their day', () async {
      await start([
        const Reply(device: [ask]),
        const Reply(device: [readMyDay]),
      ]);
      store.setAboutMe('secret');
      final run = agents.importFrom('https://a.b');
      await settle();
      agents.importer.items.whereType<Question>().single.reply('A');
      await run;

      expect(server.requests, hasLength(2));
      expect(server.requests.toString(), isNot(contains('secret')));
      expect(agents.importer.error, contains('readMyDay'));
      expect(store.conference!.toJson(), conference.toJson());
    });

    test('failure keeps the conference, and can be retried', () async {
      await start([const Reply(failure: 'Page too big'), imported]);
      store.updateFavorites(add: ['t3']);
      await agents.importFrom('https://a.b');
      expect(agents.importer.error, contains('Page too big'));
      expect(agents.review.value, isNull);
      expect(store.favoriteTalkIds, {'t3'});

      await agents.importer.retry();
      expect(agents.importer.error, isNull);
      expect(agents.review.value, isNotNull);
    });

    test('an agenda without talks is an error', () async {
      final broken = Conference(name: 'Empty', sourceUrl: '', talks: []);
      await start([
        Reply(
          text: 'Done',
          state: ImporterState(conference: broken).toJson(),
        ),
      ]);
      await agents.importFrom('https://a.b');
      expect(agents.importer.error, contains('It has no talks'));
      expect(agents.review.value, isNull);
    });

    test('a result that arrives after cancelling is ignored', () async {
      await start([imported], on: await createStore(open: false));
      server.gate = Completer();
      unawaited(agents.importFrom('https://a.b'));
      await settle();
      agents.cancelImport();
      server.gate!.complete();
      await settle();
      expect(store.conference, isNull);
      expect(agents.importer.items, isEmpty);
    });
  });
}
