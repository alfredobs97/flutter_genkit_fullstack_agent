import 'dart:io';

import 'package:conference_contract/conference_contract.dart';
import 'package:conference_server/conference_server.dart';
import 'package:conference_server/src/demo/demo_importer.dart';
import 'package:conference_server/src/demo/demo_model.dart' show DemoTurn;
import 'package:genkit/client.dart';
import 'package:genkit/experimental_client.dart';
import 'package:genkit/genkit.dart' show Genkit;
import 'package:test/test.dart';

import 'support/fake_device.dart';
import 'support/test_conference.dart';

typedef ToolCall = (
  String name,
  Map<String, dynamic> input,
  Map<String, dynamic> output,
);

void main() {
  late String origin;
  late AgentApi<ImporterState> importer;
  late AgentApi<PlannerState> planner;

  setUp(() async {
    final ai = Genkit();
    final server = await serveConference(
      ai,
      model: defineDemoModel(ai, wordDelay: Duration.zero),
      host: InternetAddress.loopbackIPv4,
      port: 0,
    );
    origin = 'http://localhost:${server.port}';
    importer = remoteAgent(
      url: '$origin$importerAgentPath',
      stateSchema: ImporterState.$schema,
    );
    planner = remoteAgent(
      url: '$origin$plannerAgentPath',
      stateSchema: PlannerState.$schema,
    );
    addTearDown(() async {
      await importer.close();
      await planner.close();
      await server.close(force: true);
    });
  });

  SessionState stateWith(Conference conference, {List<String>? plan}) =>
      SessionState(
        custom: PlannerState(
          conference: conference,
          plan: plan == null
              ? null
              : DayPlan(
                  summary: 'x',
                  talks: [
                    for (final id in plan) PlannedTalk(talkId: id, reason: 'x'),
                  ],
                ),
        ).toJson(),
      );
  List<String> planned(AgentResponse<PlannerState> response) =>
      [for (final talk in response.state!.plan!.talks) talk.talkId]..sort();
  String allText(AgentResponse<Object?> response) => [
    for (final message in response.messages)
      if (message.role == Role.model) message.text,
  ].join('\n');

  group('importer', () {
    test('imports the whole sample website', () async {
      final response = await FakeDevice().talk(
        importer,
        'Import the agenda from $origin$sampleSitePath',
      );
      printOnFailure(allText(response));

      final now = DateTime.now();
      final sample = sampleConference(
        DateTime(now.year, now.month, now.day + 1),
      );
      final conference = response.state!.conference!;
      expect(conference.name, sample.name);
      expect(conference.timeZone, sample.timeZone);
      Object facts(Talk t) => (
        t.title,
        t.start,
        t.end,
        t.room,
        t.speakers.join(),
        t.description,
        t.isBreak,
      );
      expect(
        conference.talks.map(facts),
        unorderedEquals(sample.talks.map(facts)),
      );
      expect(allText(response), startsWith('Demo mode'));
      expect('Demo mode'.allMatches(allText(response)), hasLength(1));
    });

    test('asks which of several days to import', () {
      const page = '''
## 2026-05-20
09:00 - 10:00 | Talk | - | One | Ada, Grace
## 2026-05-21
09:00 - 10:00 | Talk | Lab | Two / About it | Ada''';
      List<(String, Map<String, dynamic>)> callsAfter(List<ToolCall> results) =>
          importerStep(
            DemoTurn([
              Message(
                role: Role.user,
                content: [TextPart(text: 'http://localhost:8080/sample')],
              ),
              for (final (name, input, output) in results) ...[
                Message(
                  role: Role.model,
                  content: [
                    ToolRequestPart(
                      toolRequest: ToolRequest(name: name, input: input),
                    ),
                  ],
                ),
                Message(
                  role: Role.tool,
                  content: [
                    ToolResponsePart(
                      toolResponse: ToolResponse(name: name, output: output),
                    ),
                  ],
                ),
              ],
            ]),
          ).calls;

      final fetched = (
        'fetchPage',
        <String, dynamic>{},
        {'text': page, 'title': 'Conf', 'url': 'x', 'links': <Object>[]},
      );
      final (tool, question) = callsAfter([fetched]).single;
      expect(tool, DeviceTools.askUser);
      expect(question['options'], [
        'All days',
        'Day 1 (2026-05-20)',
        'Day 2 (2026-05-21)',
      ]);

      ToolCall answered(String? answer) =>
          (DeviceTools.askUser, question, {'answer': answer});
      List<String> published(List<ToolCall> results) => [
        for (final talk in callsAfter(results).single.$2['talks'] as List)
          (talk as Map)['title'] as String,
      ];
      expect(published([fetched, answered('Day 2 (2026-05-21)')]), ['Two']);
      // Skipped: every day, one call each.
      expect(published([fetched, answered(null)]), ['One']);
      final first = ('publishAgenda', <String, dynamic>{}, {'accepted': true});
      expect(published([fetched, answered(null), first]), ['Two']);
      expect(
        callsAfter([fetched, answered(null), first]).single.$2['append'],
        isTrue,
      );
    });

    test('refuses other websites without a request', () async {
      for (final text in [
        'Import https://flutterconf.es',
        'Import https://evil.example/sample',
        'Hello',
      ]) {
        final response = await FakeDevice().talk(importer, text);
        expect(response.text, contains('only import the sample'));
        expect(response.state?.conference, isNull);
      }
    });
  });

  group('planner', () {
    test('asks about a clash and pauses for two tools at once', () async {
      final device = FakeDevice(
        aboutMe: 'Into AI',
        answer: (input) => input.options.last,
      );
      final response = await device.talk(
        planner,
        'Plan my day',
        state: stateWith(oneDayConference()),
      );

      expect(device.pauses, [
        [DeviceTools.readMyDay],
        [DeviceTools.askUser],
        [DeviceTools.updateFavorites, DeviceTools.scheduleReminders],
      ]);
      expect(device.questions.single.options, [
        'Agents on the phone',
        'Agents on the server',
      ]);
      expect(planned(response), ['t1', 't3', 't6']);
      expect(device.favorites, {'t1', 't3', 't6'});
      expect(device.reminders, hasLength(3));
      expect(allText(response), startsWith('Demo mode'));
    });

    test('decides alone after a skip and accepts a refusal', () async {
      final device = FakeDevice(aboutMe: 'Into AI', allowsReminders: false);
      final response = await device.talk(
        planner,
        'Plan my day',
        state: stateWith(oneDayConference()),
      );
      expect(response.text, contains('You skipped my question'));
      expect(response.text, endsWith('No reminders, as you prefer.'));
      expect(planned(response), hasLength(3));
    });

    test('understands a free text answer', () async {
      final device = FakeDevice(
        aboutMe: 'Into AI',
        answer: (_) => 'the server one',
      );
      final response = await device.talk(
        planner,
        'Plan my day',
        state: stateWith(oneDayConference()),
      );
      expect(planned(response), contains('t3'));
    });

    test('respects commitments and the time to leave', () async {
      final device = FakeDevice(
        commitments: [
          Commitment(
            title: 'Call',
            start: '2026-05-20T09:30',
            end: '2026-05-20T10:15',
          ),
        ],
      );
      final response = await device.talk(
        planner,
        "I'm new to Flutter, into AI, and must leave at 15:30",
        state: stateWith(oneDayConference()),
      );
      expect(planned(response), ['t4']);
      expect(response.text, contains('respects your commitments'));
    });

    test('says when nothing fits', () async {
      final response = await FakeDevice().talk(
        planner,
        'Plan my day, I leave at 8:00',
        state: stateWith(oneDayConference()),
      );
      expect(response.text, contains('No talk fits'));
    });

    test('asks which day, unless the person said it', () async {
      final device = FakeDevice(answer: (input) => input.options.last);
      var response = await device.talk(
        planner,
        'Plan my day',
        state: stateWith(testConference()),
      );
      expect(device.questions.first.question, contains('Which day'));
      expect(planned(response), ['t7']);

      final other = FakeDevice();
      response = await other.talk(
        planner,
        'Plan day 2',
        state: stateWith(testConference()),
      );
      expect(other.questions, isEmpty);
      expect(planned(response), ['t7']);
    });

    test('shows how the server refuses a plan', () async {
      final response = await FakeDevice().talk(
        planner,
        'Show me a rejected plan',
        state: stateWith(oneDayConference()),
      );
      expect(allText(response), contains('The server refused it: '));
      expect(allText(response), contains('overlaps'));
      expect(planned(response), hasLength(3));
    });

    test('removes a talk from the plan and the favourites', () async {
      final device = FakeDevice(favorites: ['t1', 't2']);
      final response = await device.talk(
        planner,
        'Remove the keynote, please',
        state: stateWith(testConference(), plan: ['t1', 't2']),
      );
      expect(response.text, 'I removed "Opening keynote".');
      expect(planned(response), ['t2']);
      expect(device.favorites, {'t2'});
    });

    test('changes nothing when it is not clear what to remove', () async {
      final device = FakeDevice(favorites: ['t1', 't7']);
      var response = await device.talk(
        planner,
        'Remove keynote',
        state: stateWith(testConference()),
      );
      expect(device.questions.single.options, hasLength(2));
      expect(response.text, contains('left everything'));
      response = await device.talk(
        planner,
        'Remove bananas',
        state: stateWith(testConference()),
      );
      expect(response.text, contains('did not find'));
      expect(device.favorites, {'t1', 't7'});
    });

    test('sets reminders for the plan or the favourites', () async {
      final device = FakeDevice(favorites: ['t1']);
      await device.talk(
        planner,
        'Remind me 15 minutes before',
        state: stateWith(testConference()),
      );
      expect(device.reminders, ['t1']);
    });

    test('answers a simple question about the talks', () async {
      final response = await FakeDevice().talk(
        planner,
        'Which talks are about widgets?',
        state: stateWith(testConference()),
      );
      expect(response.text, contains('Workshop: widgets'));
    });

    test('explains itself when it does not understand', () async {
      final response = await FakeDevice().talk(
        planner,
        'Sing a song',
        state: stateWith(testConference()),
      );
      expect(response.text, contains('Plan my day'));
    });

    test('needs a conference', () async {
      final response = await FakeDevice().talk(planner, 'Plan my day');
      expect(response.text, contains('Use Import first'));
    });

    test('introduces itself once per conversation', () async {
      final chat = planner.chat(state: stateWith(testConference()));
      expect((await chat.send(text: 'Hello')).text, startsWith('Demo mode'));
      expect(
        (await chat.send(text: 'Hello')).text,
        isNot(contains('Demo mode')),
      );
    });
  });
}
