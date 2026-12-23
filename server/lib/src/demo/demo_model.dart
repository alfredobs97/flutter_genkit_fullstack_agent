import 'package:genkit/genkit.dart';

import 'demo_importer.dart';
import 'demo_planner.dart';

/// Defines a model that follows a script, to try the project without an API key.
///
/// Only the model is fake. It receives the same requests as Gemini and answers
/// with the same kind of messages, so the agents, tools, checks, interrupts and
/// streaming around it are the real ones.
Model defineDemoModel(
  Genkit ai, {
  Duration wordDelay = const Duration(milliseconds: 40),
}) => ai.defineModel(
  name: 'demo/scripted',
  info: ModelInfo(
    label: 'Demo script, not an LLM',
    supports: {'multiturn': true, 'tools': true, 'systemRole': true},
  ),
  fn: (request, ctx) async {
    final turn = DemoTurn(request.messages);
    final isImporter =
        request.tools?.any((t) => t.name == 'fetchPage') ?? false;
    final step = isImporter ? importerStep(turn) : plannerStep(turn);

    final isFirstAnswer = request.messages.every((m) => m.role != Role.model);
    final text = isFirstAnswer
        ? 'Demo mode: I follow a script, no AI is used. ${step.text}'
        : step.text;
    for (final word in text.split(RegExp('(?<= )'))) {
      ctx.cancel?.throwIfCancelled();
      ctx.sendChunk(ModelResponseChunk(content: [TextPart(text: word)]));
      await Future<void>.delayed(wordDelay);
    }

    final toolRequests = [
      for (final (index, (name, input)) in step.calls.indexed)
        ToolRequestPart(
          toolRequest: ToolRequest(
            ref: 'demo-${request.messages.length}-$index',
            name: name,
            input: input,
          ),
        ),
    ];
    if (toolRequests.isNotEmpty) {
      ctx.sendChunk(ModelResponseChunk(content: toolRequests));
    }
    return ModelResponse(
      finishReason: FinishReason.stop,
      message: Message(
        role: Role.model,
        content: [
          TextPart(text: text),
          ...toolRequests,
        ],
      ),
    );
  },
);

/// What the script says and the tools it calls. Without calls the turn ends.
typedef DemoStep = ({String text, List<(String, Map<String, dynamic>)> calls});

DemoStep say(String text) => (text: text, calls: const []);

DemoStep call(String text, List<(String, Map<String, dynamic>)> calls) =>
    (text: text, calls: calls);

/// The last message of the person and the tool results that followed it.
///
/// The scripts keep no memory. Like a real model, they decide the next step
/// from the messages alone.
class DemoTurn {
  DemoTurn(List<Message> messages) {
    final start = messages.lastIndexWhere((m) => m.role == Role.user);
    if (start < 0) return;
    text = messages[start].text;
    // Genkit answers a model message with one tool message in the same order.
    for (var i = start + 1; i + 1 < messages.length; i++) {
      if (messages[i + 1].role != Role.tool) continue;
      final requests = messages[i].content.map((p) => p.toolRequest).nonNulls;
      final responses = messages[i + 1].content
          .map((p) => p.toolResponse)
          .nonNulls
          .toList();
      for (final (index, request) in requests.indexed) {
        _results.add((
          name: request.name,
          input: request.input,
          output: _asMap(responses[index].output),
        ));
      }
    }
  }

  String text = '';
  final _results =
      <({String name, Object? input, Map<String, dynamic> output})>[];

  List<Map<String, dynamic>> outputsOf(String tool) => [
    for (final result in _results)
      if (result.name == tool) result.output,
  ];

  /// The answer to an `askUser` with [question], or null if it was not asked.
  /// The answer inside is null when the person skipped it.
  ({String? text})? answerTo(String question) {
    for (final result in _results) {
      if (_asMap(result.input)['question'] == question) {
        return (text: result.output['answer'] as String?);
      }
    }
    return null;
  }

  static Map<String, dynamic> _asMap(Object? json) =>
      json is Map ? json.cast<String, dynamic>() : const {};
}

String problemsIn(Map<String, dynamic> output) =>
    (output['problems'] as List? ?? const []).join(' ');

/// The `yyyy-mm-dd` part of a conference local time.
String dayOf(String time) => time.substring(0, 10);

String dayLabel(List<String> days, String day) =>
    'Day ${days.indexOf(day) + 1} ($day)';

/// Finds the day that [text] mentions, as a date or as "day 2".
String? findDay(String? text, List<String> days) {
  final words = (text ?? '').toLowerCase();
  for (final (index, day) in days.indexed) {
    if (words.contains(day) ||
        RegExp('\\bday ${index + 1}\\b').hasMatch(words)) {
      return day;
    }
  }
  return null;
}
