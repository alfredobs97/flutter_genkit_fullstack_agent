import 'dart:io';

import 'package:conference_contract/conference_contract.dart';
import 'package:conference_server/conference_server.dart';
import 'package:genkit/genkit.dart';
import 'package:genkit_google_genai/genkit_google_genai.dart';
import 'package:logging/logging.dart';

/// Every one of them has a free tier. The best one goes first, and the last one
/// has the largest free quota.
const _defaultModels =
    'gemini-4-hydrogen, gemini-helium, gemini-3.8-flash, gemini-3.5-flash-lite';

Future<void> main(List<String> arguments) async {
  final env = readEnvironment(File.fromUri(Platform.script.resolve('../.env')));
  final apiKey = env['GEMINI_API_KEY'] ?? '';
  final isDemo = arguments.contains('--demo');
  if (apiKey.isEmpty && !isDemo) {
    stderr.writeln(
      'GEMINI_API_KEY is missing, so the agents cannot start.\n'
      'Create a key at https://aistudio.google.com/apikey and add this line to '
      'server/.env:\n'
      '  GEMINI_API_KEY=your-key\n'
      'Or try the app without a key, with scripted answers instead of AI:\n'
      '  fvm dart run server/bin/server.dart --demo',
    );
    exitCode = 64;
    return;
  }
  final modelNames = [
    for (final name in (env['GEMINI_MODEL'] ?? _defaultModels).split(','))
      if (name.trim().isNotEmpty) name.trim(),
  ];
  if (modelNames.isEmpty && !isDemo) {
    stderr.writeln(
      'GEMINI_MODEL has no model names. Write one or several, separated by '
      'commas, or remove it to use the default ones.',
    );
    exitCode = 64;
    return;
  }

  Logger.root.onRecord.listen(
    (record) => stdout.writeln(
      '${record.level.name}: ${record.message}'
      '${record.error == null ? '' : ' (${record.error})'}',
    ),
  );

  final Genkit ai;
  final ModelRef model;
  if (isDemo) {
    ai = Genkit();
    model = defineDemoModel(ai);
    stdout.writeln(
      'DEMO MODE: the answers follow a script and no LLM is called.\n'
      'Only the sample conference can be imported.',
    );
  } else {
    // Passed explicitly because the plugin prefers GOOGLE_API_KEY.
    ai = Genkit(plugins: [googleAI(apiKey: apiKey)]);
    model = defineModelChain(ai, [
      for (final name in modelNames) googleAI.gemini(name),
    ]);
    stdout.writeln('Models, in order: ${modelNames.join(', ')}');
  }
  final server = await serveConference(
    ai,
    model: model,
    port: int.tryParse(env['PORT'] ?? '') ?? 8080,
  );

  final origin = 'http://localhost:${server.port}';
  stdout.writeln(
    'Lanyard agents (${model.name}):\n'
    '  $origin$importerAgentPath\n'
    '  $origin$plannerAgentPath\n'
    'Sample conference website: $origin$sampleSitePath',
  );
}
