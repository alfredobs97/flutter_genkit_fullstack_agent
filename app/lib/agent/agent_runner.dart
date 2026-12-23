import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:genkit/client.dart';
import 'package:genkit/experimental_client.dart';
import 'package:http/http.dart' as http;
import 'package:schemantic/schemantic.dart';

import '../data/conference_store.dart';
import 'activity_log.dart';
import 'chat_items.dart';
import 'device_tool_runner.dart';

/// Talks to one agent on the server and lends it this device.
class AgentRunner<State> extends ChangeNotifier {
  AgentRunner({
    required this.name,
    required this._serverUrl,
    required String path,
    required SchemanticType<State> stateType,
    required this._readState,
    required ConferenceStore store,
    required Set<String> deviceTools,
    required this.log,
    required http.Client client,
    this.onState,
    this.onFinished,
  }) {
    _agent = remoteAgent<State>(
      url: '$_serverUrl$path',
      stateSchema: stateType,
      httpClient: client,
    );
    _device = DeviceToolRunner(
      store,
      agent: name,
      allowed: deviceTools,
      show: show,
      log: log,
    );
  }

  /// An agent that keeps asking for the device is going in circles.
  static const maxRounds = 10;

  /// A model can be silent for minutes while it writes a long agenda.
  static const silenceLimit = Duration(minutes: 5);

  static const _cutShort = {
    AgentFinishReason.length,
    AgentFinishReason.blocked,
    AgentFinishReason.aborted,
  };

  final String name;
  final ActivityLog log;
  final items = <ChatItem>[];

  /// After every response, also when the turn is only paused.
  final void Function(State state)? onState;

  /// Once, when the agent has nothing more to ask.
  final void Function(State? state)? onFinished;

  final String _serverUrl;
  final Map<String, dynamic> Function() _readState;
  late final AgentApi<State> _agent;
  late final DeviceToolRunner _device;

  List<Message> _history = [];

  /// Not answered yet. After an error it can be sent again.
  UserMessage? _pending;
  AgentTurn<State>? _turn;
  Timer? _silence;
  int _run = 0;
  bool _disposed = false;

  bool busy = false;
  String? error;

  /// The latest state of the current run, even if it is not final.
  State? preview;

  /// What the current run did on the server.
  late ServerCalls serverCalls = ServerCalls(log, name);

  bool get isWaitingForPerson =>
      items.any((item) => item is PersonRequest && item.isOpen);

  /// The interrupt loop, the heart of a full-stack agent.
  ///
  /// The agent runs on the server until it needs this device. Then its turn
  /// pauses, we run the requested tools here, and we resume with the results.
  Future<AgentResponse<State>> _converse(String message, int run) async {
    // The server stores nothing: every turn starts from what the app knows.
    var chat = _agent.chat(
      state: SessionState(custom: _readState(), messages: [..._history]),
    );
    var response = await _listen(chat, chat.sendStream(text: message), run);

    for (var round = 0; response.interrupts.isNotEmpty; round++) {
      if (round == maxRounds) throw const _TooManyRounds();
      // One response can hold several interrupts. Answer all of them at once.
      final answers = <ToolResponsePart>[];
      for (final interrupt in response.interrupts) {
        _log(Actor.server, 'Paused, needs ${interrupt.name}');
        final output = await _device.run(interrupt.name, interrupt.input);
        _stopIfCancelled(run);
        answers.add(interrupt.respond(output));
      }
      // The stream can lose its last chunks and leave the state of `chat`
      // behind, so continue from the state of the response instead.
      chat = _agent.chat(state: response.raw.state);
      response = await _listen(chat, chat.resumeStream(respond: answers), run);
    }
    return response;
  }

  /// Follows one response. The stream is only a preview: the final response
  /// decides what was said and what the state is.
  Future<AgentResponse<State>> _listen(
    AgentChat<State> chat,
    AgentTurn<State> turn,
    int run,
  ) async {
    _turn = turn;
    _expectSignOfLife(run);
    final firstMessage = chat.messages.length;
    final firstItem = items.length;
    num? index;

    await for (final chunk in turn.stream) {
      _stopIfCancelled(run);
      _expectSignOfLife(run);
      final model = chunk.raw.modelChunk;
      _observe(model?.content);
      preview = chunk.custom ?? preview;
      if (chunk.text.isNotEmpty) {
        if (items.length == firstItem || model?.index != index) {
          items.add(AgentMessage());
          index = model?.index;
        }
        (items.last as AgentMessage).text += chunk.text;
      }
      notifyListeners();
    }

    final response = await turn.response;
    _stopIfCancelled(run);
    _silence?.cancel();
    if (_cutShort.contains(response.finishReason)) {
      throw _Unfinished(response.finishReason.value);
    }

    // Replace the streamed preview with the final messages.
    items.length = firstItem;
    for (final message in response.messages.skip(firstMessage)) {
      _observe(message.content);
      final text = message.content.map((part) => part.text ?? '').join();
      if (message.role == Role.model && text.trim().isNotEmpty) {
        items.add(AgentMessage()..text = text);
      }
    }
    preview = response.state;
    if (response.state case final state?) onState?.call(state);
    notifyListeners();
    return response;
  }

  // Starting

  Future<void> send(String text) async {
    final message = UserMessage(text.trim());
    if (busy || message.text.isEmpty) return;
    items.add(message);
    _log(Actor.you, 'Said "${message.text}"');
    await _start(message);
  }

  /// Sends the last message again after an error.
  Future<void> retry() async {
    final message = _pending;
    if (busy || error == null || message == null) return;
    await _start(message);
  }

  Future<void> _start(UserMessage message) async {
    final run = ++_run;
    _pending = message..forgotten = false;
    busy = true;
    error = null;
    preview = null;
    serverCalls = ServerCalls(log, name);
    notifyListeners();
    try {
      final response = await _converse(message.text, run);
      _history = response.messages;
      if (items.last is UserMessage) {
        items.add(AgentMessage()..text = '(No answer)');
      }
      onFinished?.call(response.state);
      _pending = null;
      _finish();
    } on RunCancelled {
      // Whoever cancelled has already updated the screen.
    } catch (e) {
      if (run == _run) _finish(error: _explain(e));
    }
  }

  void _observe(List<Part>? parts) =>
      serverCalls.observe(parts ?? const [], deviceTools: DeviceToolRunner.all);

  void _log(Actor actor, String title) =>
      log.entries.add(ActivityEntry(name, actor, title));

  void show(ChatItem item) {
    items.add(item);
    notifyListeners();
  }

  // Stopping

  /// Frees the screen at once, even when the server never answers.
  void stop() {
    if (busy) _finish();
  }

  void startOver() {
    _finish();
    items.clear();
    _history = [];
    _pending = null;
    notifyListeners();
  }

  void _finish({String? error}) {
    _run++;
    _silence?.cancel();
    _turn?.abort();
    _turn = null;
    items.whereType<PersonRequest<Object?>>().forEach((r) => r.cancel());
    _pending?.forgotten = true;
    busy = false;
    this.error = error;
    notifyListeners();
  }

  void _stopIfCancelled(int run) {
    if (run != _run) throw const RunCancelled();
  }

  void _expectSignOfLife(int run) {
    _silence?.cancel();
    _silence = Timer(silenceLimit, () {
      if (run == _run) _finish(error: _explain(TimeoutException('silence')));
    });
  }

  String _explain(Object e) => switch (e) {
    TimeoutException() => 'The agent server at $_serverUrl stopped answering.',
    _ when _isConnectionProblem(e) =>
      'The agent server is not reachable at $_serverUrl. Start it from the '
          'root of the repository. Without an API key:\n'
          'fvm dart run server/bin/server.dart --demo\n'
          'With your key in server/.env, leave out --demo.',
    DeviceToolException(:final message) => message,
    FormatException(:final message) =>
      'The $name sent an agenda that this app cannot use. $message',
    _TooManyRounds() =>
      'The $name asked for this device more than $maxRounds times in one '
          'turn, so the app stopped it.',
    _Unfinished(:final reason) => 'The $name stopped early ($reason).',
    AgentError(:final message) => 'The $name failed: $message',
    _ => 'Something went wrong: $e',
  };

  static bool _isConnectionProblem(Object? e) => switch (e) {
    http.ClientException() => true,
    AgentError(:final details) => _isConnectionProblem(details),
    GenkitException(:final cause?) => _isConnectionProblem(cause),
    _ => false,
  };

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _finish();
    super.dispose();
  }
}

class _TooManyRounds implements Exception {
  const _TooManyRounds();
}

class _Unfinished implements Exception {
  const _Unfinished(this.reason);
  final String reason;
}
