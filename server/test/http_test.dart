import 'dart:convert';
import 'dart:io';

import 'package:conference_contract/conference_contract.dart';
import 'package:conference_server/conference_server.dart';
import 'package:genkit/client.dart';
import 'package:genkit/experimental_client.dart';
import 'package:genkit/genkit.dart' show Genkit, ModelRequest;
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import 'support/fake_device.dart';
import 'support/scripted_model.dart';
import 'support/test_conference.dart';

/// Delivers a whole answer in one network read, as a fast network may do.
class _OneReadClient extends http.BaseClient {
  final _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request);
    return http.StreamedResponse(
      Stream.value(await response.stream.toBytes()),
      response.statusCode,
    );
  }

  @override
  void close() => _inner.close();
}

void main() {
  late ScriptedModel script;
  late HttpServer server;
  late AgentApi<PlannerState> planner;

  Future<void> start(
    List<Object> steps, {
    List<String> allowedOrigins = const ['*'],
  }) async {
    final ai = Genkit();
    script = ScriptedModel(ai, steps);
    server = await serveConference(
      ai,
      model: script.model,
      host: InternetAddress.loopbackIPv4,
      port: 0,
      allowedOrigins: allowedOrigins,
    );
    planner = remoteAgent<PlannerState>(
      url: 'http://localhost:${server.port}$plannerAgentPath',
      stateSchema: PlannerState.$schema,
    );
    addTearDown(() async {
      await planner.close();
      await server.close(force: true);
    });
  }

  test('state survives four device tools and a restart of the app', () async {
    Map<String, dynamic> commitments(ModelRequest request) =>
        (toolOutputs(request, DeviceTools.readMyDay).single as Map).cast();
    await start([
      // A server tool in the same batch as an interrupt.
      [('getAgenda', {}), (DeviceTools.readMyDay, {})],
      [
        (
          DeviceTools.askUser,
          {
            'question': 'Which?',
            'options': ['t3', 't4'],
          },
        ),
      ],
      (ModelRequest request) => <ToolCall>[
        (
          'proposePlan',
          {
            'summary': 'Agents',
            'talks': [
              {
                'talkId':
                    (toolOutputs(request, DeviceTools.askUser).single
                        as Map)['answer'],
                'reason': 'Fits',
              },
            ],
            'commitments': commitments(request)['commitments'],
          },
        ),
      ],
      [
        (
          DeviceTools.updateFavorites,
          {
            'add': ['t3'],
            'remove': <String>[],
          },
        ),
        (
          DeviceTools.scheduleReminders,
          {
            'talkIds': ['t3'],
            'minutesBefore': 10,
          },
        ),
      ],
      'Your day is ready',
      'Hello again',
    ]);

    final conference = testConference();
    var chat = planner.chat(
      state: SessionState(
        custom: PlannerState(conference: conference).toJson(),
      ),
    );
    final device = FakeDevice(
      commitments: [
        Commitment(
          title: 'Train',
          start: '2026-05-20T15:30',
          end: '2026-05-20T18:00',
        ),
      ],
      allowsReminders: false,
      answer: (input) => input.options.first,
    );
    final asked = <List<String>>[];
    var response = await chat.send(text: 'Plan my day');
    while (response.interrupts.isNotEmpty) {
      asked.add([for (final i in response.interrupts) i.name]);
      expect(response.state!.conference!.toJson(), conference.toJson());

      // Store and restore as JSON, as if the app had been closed while waiting.
      final saved = jsonEncode(response.raw.state!.toJson());
      chat = planner.chat(
        state: SessionState.fromJson(jsonDecode(saved) as Map<String, dynamic>),
      );
      response = await chat.resume(
        respond: [
          for (final i in response.interrupts) i.respond(device.run(i)),
        ],
      );
    }

    expect(asked, [
      [DeviceTools.readMyDay],
      [DeviceTools.askUser],
      [DeviceTools.updateFavorites, DeviceTools.scheduleReminders],
    ]);
    expect(response.text, 'Your day is ready');
    expect(response.state!.plan!.talks.single.talkId, 't3');
    expect(
      toolOutputs(script.requests[1], 'getAgenda').single,
      containsPair('conference', isA<Map>()),
    );
    expect(
      toolOutputs(script.requests[4], DeviceTools.scheduleReminders).single,
      containsPair('approved', false),
    );

    // Only the agenda and the plan, without messages: a new conversation.
    final fresh = planner.chat(
      state: SessionState(custom: response.state!.toJson()),
    );
    final hello = await fresh.send(text: 'Hi');
    expect(hello.state!.toJson(), response.state!.toJson());
    expect(
      script.requests.last.messages.where((m) => m.text == 'Plan my day'),
      isEmpty,
    );
  });

  test('the app hands the imported conference to the planner', () async {
    await start([
      <ToolCall>[
        ('fetchPage', {'url': 'http://127.0.0.1/'}),
      ],
      <ToolCall>[
        (
          DeviceTools.askUser,
          {
            'question': 'Which day?',
            'options': ['1', '2'],
          },
        ),
      ],
      <ToolCall>[
        (
          'publishAgenda',
          {
            'name': 'Conf',
            'sourceUrl': 'https://conf.example/',
            'talks': [
              {
                'title': 'Only talk',
                'speakers': <String>[],
                'start': '2026-05-20T09:00',
                'end': '2026-05-20T10:00',
                'isBreak': false,
              },
            ],
          },
        ),
      ],
      'Imported',
      <ToolCall>[('getAgenda', {})],
      'One talk',
    ]);
    final importer = remoteAgent<ImporterState>(
      url: 'http://localhost:${server.port}$importerAgentPath',
      stateSchema: ImporterState.$schema,
    );
    addTearDown(importer.close);
    final chat = importer.chat();
    var response = await chat.send(text: 'https://conf.example/');
    response = await chat.resume(
      respond: [
        response.interrupts.single.respond({'answer': '1'}),
      ],
    );
    final conference = response.state!.conference!;

    await planner
        .chat(
          state: SessionState(
            custom: PlannerState(conference: conference).toJson(),
          ),
        )
        .send(text: 'What is on?');
    final agenda = toolOutputs(script.requests.last, 'getAgenda').single as Map;
    expect(agenda['conference'], conference.toJson());
    // The planner never sees what the importer read.
    expect(toolOutputs(script.requests.last, 'fetchPage'), isEmpty);
  });

  // Genkit 1.0.3 can drop the last stream chunks, and then `chat.state` is old.
  // Continuing from the state in the response is safe.
  test('the next turn is right even when stream chunks are lost', () async {
    await start([
      [
        (
          'proposePlan',
          {
            'summary': 'Agents',
            'talks': [
              {'talkId': 't3', 'reason': 'Fits'},
            ],
            'commitments': <Object>[],
          },
        ),
      ],
      'Your day is ready',
      [('getAgenda', {})],
      'Bye',
    ]);
    final client = _OneReadClient();
    addTearDown(client.close);
    final fast = remoteAgent<PlannerState>(
      url: 'http://localhost:${server.port}$plannerAgentPath',
      stateSchema: PlannerState.$schema,
      httpClient: client,
    );
    final conference = testConference();
    final first = await fast
        .chat(
          state: SessionState(
            custom: PlannerState(conference: conference).toJson(),
          ),
        )
        .send(text: 'Plan my day');
    expect(first.text, 'Your day is ready');
    expect(first.state!.plan!.summary, 'Agents');

    await fast.chat(state: first.raw.state).send(text: 'What is my plan?');
    expect(
      toolOutputs(script.requests.last, 'getAgenda').single,
      containsPair('plan', containsPair('summary', 'Agents')),
    );
  });

  test('serves the sample website', () async {
    await start([]);
    Future<(int, String)> get(String path) async {
      final client = HttpClient();
      final request = await client.get('localhost', server.port, path);
      final response = await request.close();
      final body = await utf8.decodeStream(response);
      client.close();
      return (response.statusCode, body);
    }

    final sample = sampleConference(DateTime.now()).talks.last;
    expect((await get(sampleSitePath)).$2, isNot(contains(sample.title)));
    expect((await get('$sampleSitePath/schedule')).$2, contains(sample.title));
    expect((await get('/nope')).$1, HttpStatus.notFound);
  });

  test('browsers may send the Genkit stream header', () async {
    await start([]);
    final client = HttpClient();
    addTearDown(client.close);
    final request = await client.open(
      'OPTIONS',
      'localhost',
      server.port,
      plannerAgentPath,
    );
    request.headers.set('origin', 'http://localhost:5000');
    final response = await request.close();
    expect(response.statusCode, HttpStatus.noContent);
    expect(response.headers.value('transfer-encoding'), isNull);
    expect(
      response.headers.value('access-control-allow-headers'),
      contains('X-Genkit-Stream-Id'),
    );
  });

  test('only the allowed origins may call from a browser', () async {
    await start([], allowedOrigins: ['https://lanyard.example']);
    Future<String?> allowed(String origin) async {
      final request = http.Request(
        'OPTIONS',
        Uri.parse('http://localhost:${server.port}$plannerAgentPath'),
      )..headers['origin'] = origin;
      final response = await request.send();
      return response.headers['access-control-allow-origin'];
    }

    expect(await allowed('https://lanyard.example'), 'https://lanyard.example');
    expect(await allowed('https://other.example'), isNull);
  });

  test('refuses a request that is too big', () async {
    await start([]);
    final response = await http.post(
      Uri.parse('http://localhost:${server.port}$plannerAgentPath'),
      body: List.filled(9 * 1024 * 1024, 0),
    );
    expect(response.statusCode, HttpStatus.requestEntityTooLarge);
    expect(script.requests, isEmpty);
  });
}
