import 'package:conference_server/conference_server.dart';
import 'package:genkit/genkit.dart';
import 'package:test/test.dart';

void main() {
  late Genkit ai;
  late List<String> calls;
  late DateTime now;

  setUp(() {
    ai = Genkit();
    calls = [];
    now = DateTime(2026);
  });

  Model fake(String name, [StatusCode? error]) => ai.defineModel(
    name: name,
    fn: (request, ctx) async {
      calls.add(name);
      if (error != null) throw GenkitException('$name failed', status: error);
      return ModelResponse(
        finishReason: FinishReason.stop,
        message: Message(
          role: Role.model,
          content: [TextPart(text: name)],
        ),
      );
    },
  );

  /// Never answers, and stops when it is cancelled, like an HTTP request.
  Model silent(String name) => ai.defineModel(
    name: name,
    fn: (request, ctx) async {
      calls.add(name);
      await ctx.cancel!.whenCancelled;
      throw CancelledException();
    },
  );

  Model chainOf(List<Model> models) => defineModelChain(
    ai,
    models,
    patience: const Duration(milliseconds: 20),
    now: () => now,
  );

  // `generate` returns the error of a model instead of throwing it.
  Future<String?> ask(Model model) async {
    final result = await ai.generate(model: model, prompt: 'Hi');
    return result.error?.status ?? result.text;
  }

  for (final (problem, broken, rest) in [
    (
      'has no quota',
      () => fake('best', StatusCode.resourceExhausted),
      const Duration(hours: 1),
    ),
    (
      'is overloaded',
      () => fake('best', StatusCode.unavailable),
      const Duration(minutes: 1),
    ),
    ('says nothing', () => silent('best'), const Duration(minutes: 5)),
  ]) {
    test('a model that $problem rests, and the next one answers', () async {
      final chain = chainOf([broken(), fake('second')]);
      expect(await ask(chain), 'second');
      now = now.add(rest - const Duration(seconds: 1));
      expect(await ask(chain), 'second');
      expect(calls, ['best', 'second', 'second']);

      now = now.add(const Duration(seconds: 1));
      await ask(chain);
      expect(calls.skip(3), ['best', 'second']);
    });
  }

  test('other errors are not hidden', () async {
    final chain = chainOf([
      fake('best', StatusCode.invalidArgument),
      fake('second'),
    ]);
    expect(await ask(chain), StatusCode.invalidArgument.wireName);
    expect(calls, ['best']);
  });

  test('the last model never rests and reports its error', () async {
    final chain = chainOf([fake('only', StatusCode.resourceExhausted)]);
    expect(await ask(chain), StatusCode.resourceExhausted.wireName);
    expect(await ask(chain), StatusCode.resourceExhausted.wireName);
    expect(calls, ['only', 'only']);
  });
}
