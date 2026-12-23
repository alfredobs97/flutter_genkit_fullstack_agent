import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:genkit/client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lanyard/agent/agents.dart';
import 'package:lanyard/data/conference_store.dart';
import 'package:lanyard/data/reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_conference.dart';

/// The day before [conference].
final now = DateTime.utc(2026, 5, 19, 12);
final conference = testConference(DateTime(2026, 5, 20));

Future<ConferenceStore> createStore({
  FakeReminders? reminders,
  bool open = true,
  bool keepStorage = false,
}) async {
  if (!keepStorage) SharedPreferences.setMockInitialValues({});
  final store = ConferenceStore(
    await SharedPreferences.getInstance(),
    reminders ?? FakeReminders(),
    now: () => now,
  );
  if (open) store.openConference(conference);
  return store;
}

class FakeReminders implements Reminders {
  final scheduled = <int, DateTime>{};
  int requests = 0;
  RemindersUnavailable? unavailable;
  Object? failure;

  /// When set, scheduling waits for it.
  Completer<void>? gate;

  @override
  Future<void> prepare() async {
    if (unavailable case final reason?) throw reason;
  }

  @override
  Future<void> schedule(
    int id, {
    required String title,
    required String body,
    required DateTime at,
  }) async {
    requests++;
    if (failure case final failure?) throw failure;
    await gate?.future;
    scheduled[id] = at;
  }

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Future<void> cancelAll() async => scheduled.clear();
}

typedef ToolCall = (String name, Map<String, dynamic> input);

/// One scripted response of the agent.
class Reply {
  const Reply({
    this.text,
    this.server = const [],
    this.device = const [],
    this.state,
    this.failure,
    this.loseChunks = false,
    this.finishReason,
    this.staleState,
  });

  final String? text;

  /// Server tools that already ran: name, input and output.
  final List<(String, Map<String, dynamic>, Object)> server;

  /// Device tools the turn pauses for.
  final List<ToolCall> device;

  /// Null keeps the state that the app sent.
  final Map<String, dynamic>? state;
  final String? failure;

  /// Only the final result arrives, as genkit 1.0.3 sometimes does.
  final bool loseChunks;

  /// Null for a normal end.
  final String? finishReason;

  /// An older state that arrives in the stream, before the final [state].
  final Map<String, dynamic>? staleState;
}

/// Speaks the wire format of stateless Genkit agents. Repeats the last reply.
class FakeServer {
  FakeServer(this.replies);

  final List<Reply> replies;
  final requests = <Map<String, dynamic>>[];
  final paths = <String>[];

  /// When set, answers wait for it.
  Completer<void>? gate;

  http.Client get client => MockClient.streaming((request, body) async {
    final json = jsonDecode(await body.bytesToString()) as Map<String, dynamic>;
    requests.add(json);
    paths.add(request.url.path);
    await gate?.future;
    return http.StreamedResponse(
      Stream.fromIterable(
        _events(
          json,
          replies[min(requests.length, replies.length) - 1],
        ).map((event) => utf8.encode('data: ${jsonEncode(event)}\n\n')),
      ),
      200,
    );
  });

  /// The device tool outputs of request [index].
  Map<String, dynamic> toolOutputs(int index) => {
    for (final part in requests[index]['data']['resume']['respond'] as List)
      part['toolResponse']['name'] as String: part['toolResponse']['output'],
  };

  Iterable<Map<String, dynamic>> _events(
    Map<String, dynamic> request,
    Reply reply,
  ) sync* {
    final Reply(:text, :state, :failure) = reply;
    if (failure != null) {
      yield {
        'result': {
          'finishReason': 'failed',
          'error': {'status': 'INTERNAL', 'message': failure},
        },
      };
      return;
    }

    final sent = request['init']['state'] as Map<String, dynamic>;
    final number = requests.length;
    final messages = [
      ...?sent['messages'] as List?,
      ?request['data']['message'],
    ];
    void say(Role role, List<Part> content) => messages.add(
      jsonDecode(jsonEncode(Message(role: role, content: content))),
    );
    for (final (index, (name, input, output)) in reply.server.indexed) {
      final ref = '$number-$index';
      say(Role.model, [
        ToolRequestPart(
          toolRequest: ToolRequest(name: name, ref: ref, input: input),
        ),
      ]);
      say(Role.tool, [
        ToolResponsePart(
          toolResponse: ToolResponse(name: name, ref: ref, output: output),
        ),
      ]);
    }
    say(Role.model, [
      if (text != null) TextPart(text: text),
      for (final (index, (name, input)) in reply.device.indexed)
        ToolRequestPart(
          toolRequest: ToolRequest(
            name: name,
            ref: '$number-d$index',
            input: input,
          ),
          metadata: {'interrupt': true},
        ),
    ]);

    // A burst, so the app is still reading it when the result arrives.
    for (var i = 0; reply.staleState != null && i < 50; i++) {
      yield {
        'message': {
          'customPatch': [
            {'op': 'replace', 'path': '', 'value': reply.staleState},
          ],
        },
      };
    }
    if (!reply.loseChunks && text != null) {
      final half = text.length ~/ 2;
      for (final piece in [text.substring(0, half), text.substring(half)]) {
        yield {
          'message': {
            'modelChunk': {
              'role': 'model',
              'index': 0,
              'content': [
                {'text': piece},
              ],
            },
          },
        };
      }
    }
    yield {
      'result': {
        'finishReason':
            reply.finishReason ??
            (reply.device.isEmpty ? 'stop' : 'interrupted'),
        'message': messages.last,
        'state': {'custom': state ?? sent['custom'], 'messages': messages},
      },
    };
  }
}

Agents createAgents(ConferenceStore store, FakeServer server) =>
    Agents(store, serverUrl: 'http://localhost:8080', client: server.client);

/// Lets pending futures and streams run.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));
