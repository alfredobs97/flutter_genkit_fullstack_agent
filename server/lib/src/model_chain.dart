import 'dart:async';

import 'package:genkit/genkit.dart';
import 'package:logging/logging.dart';

final _log = Logger('conference_server');

/// Defines a model that passes each request to the first of [models] that can
/// answer.
///
/// Free quotas are counted per model. When one runs out, the next one takes
/// over, even in the middle of a conversation. The same happens when a model is
/// overloaded or says nothing for [patience].
///
/// A model that failed rests for a while, so it does not cost a useless request
/// every time. The last one never rests, because nobody comes after it.
///
/// A model that fails halfway leaves its first words in the stream, before the
/// answer of the next one. The final response is right, so clients must treat
/// the stream as a preview.
Model defineModelChain(
  Genkit ai,
  List<ModelRef> models, {
  Duration patience = const Duration(seconds: 45),
  DateTime Function() now = DateTime.now,
}) {
  final restingUntil = <String, DateTime>{};
  return ai.defineModel(
    name: 'lanyard/chain',
    info: ModelInfo(
      label: models.map((model) => model.name).join(', then '),
      supports: {'multiturn': true, 'tools': true, 'systemRole': true},
    ),
    fn: (request, ctx) async {
      for (final ModelRef(:name) in models.take(models.length - 1)) {
        if (restingUntil[name]?.isAfter(now()) ?? false) continue;

        final attempt = CancellationController();
        final unlink = ctx.cancel?.link(attempt);
        var isSilent = false;
        final silence = Timer(patience, () {
          isSilent = true;
          attempt.cancel();
        });
        try {
          return await _run(ai, name, request, ctx, attempt.token, (chunk) {
            silence.cancel();
            ctx.sendChunk(chunk);
          });
        } on GenkitException catch (error) {
          final (reason, rest) = switch (error.status) {
            _ when isSilent => ('is silent', const Duration(minutes: 5)),
            .resourceExhausted => ('has no quota', const Duration(hours: 1)),
            .unavailable => ('is overloaded', const Duration(minutes: 1)),
            _ => throw error,
          };
          restingUntil[name] = now().add(rest);
          _log.warning('$name $reason. It rests for ${rest.inMinutes} min.');
        } finally {
          silence.cancel();
          unlink?.call();
        }
      }
      return _run(
        ai,
        models.last.name,
        request,
        ctx,
        ctx.cancel,
        ctx.sendChunk,
      );
    },
  );
}

Future<ModelResponse> _run(
  Genkit ai,
  String name,
  ModelRequest request,
  ActionFnArg<ModelResponseChunk, ModelRequest, void> ctx,
  CancellationToken? cancel,
  void Function(ModelResponseChunk chunk) onChunk,
) async {
  final model = await ai.registry.lookupAction(.model, name) as Model;
  final response = await model(
    request,
    onChunk: onChunk,
    context: ctx.context,
    cancel: cancel,
  );
  _log.info('$name answered.');
  return response;
}
