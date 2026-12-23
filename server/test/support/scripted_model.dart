import 'package:genkit/genkit.dart';

typedef ToolCall = (String name, Map<dynamic, dynamic> input);

/// A model that plays back [steps], one per call, and keeps what it was sent.
///
/// A step is a text, a list of tool calls, or a function of the request.
class ScriptedModel {
  ScriptedModel(Genkit ai, List<Object> steps) {
    model = ai.defineModel(
      name: 'test/scripted',
      fn: (request, ctx) async {
        requests.add(request);
        var step = steps[requests.length - 1];
        if (step is Object Function(ModelRequest)) step = step(request);
        final content = <Part>[
          if (step is String)
            for (final word in step.split(RegExp('(?<= )')))
              TextPart(text: word)
          else
            for (final (index, (name, input))
                in (step as List).cast<ToolCall>().indexed)
              ToolRequestPart(
                toolRequest: ToolRequest(
                  ref: '${requests.length}-$index',
                  name: name,
                  input: input.cast<String, dynamic>(),
                ),
              ),
        ];
        for (final part in content) {
          ctx.sendChunk(ModelResponseChunk(content: [part]));
        }
        return ModelResponse(
          finishReason: FinishReason.stop,
          message: Message(role: Role.model, content: content),
        );
      },
    );
  }

  late final Model model;
  final requests = <ModelRequest>[];
}

/// The outputs that [request] carries for the tool called [name], in order.
List<Object?> toolOutputs(ModelRequest request, String name) => [
  for (final message in request.messages)
    for (final part in message.content)
      if (part.toolResponse case final response? when response.name == name)
        response.output,
];
