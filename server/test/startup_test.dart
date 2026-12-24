import 'dart:convert';
import 'dart:io';

import 'package:conference_contract/conference_contract.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

void main() {
  test('does not start when GEMINI_MODEL has no names', () async {
    final result = await Process.run(
      Platform.resolvedExecutable,
      ['run', 'bin/server.dart'],
      environment: {'GEMINI_API_KEY': 'unused', 'GEMINI_MODEL': ' , '},
    ).timeout(const Duration(seconds: 25));
    expect(result.exitCode, 64);
    expect(result.stderr, contains('GEMINI_MODEL'));
  });

  test('finishes the open request when the host stops it', () async {
    final process = await Process.start(
      Platform.resolvedExecutable,
      ['bin/server.dart', '--demo'],
      environment: {'PORT': '0'},
    );
    addTearDown(() => process.kill(ProcessSignal.sigkill));
    // A broadcast stream stays open after `firstWhere`. The server fails when it
    // writes to a closed one.
    final output = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .asBroadcastStream();
    final ready = await output.firstWhere(
      (line) => line.startsWith('Sample conference website'),
    );
    final origin = Uri.parse(ready.split(' ').last).origin;

    final client = http.Client();
    addTearDown(client.close);
    final request =
        http.Request('POST', Uri.parse('$origin$plannerAgentPath?stream=true'))
          ..headers['content-type'] = 'application/json'
          ..body = jsonEncode({
            'data': {
              'message': {
                'role': 'user',
                'content': [
                  {'text': 'Hello'},
                ],
              },
            },
            'init': {
              'state': {'custom': <String, Object>{}, 'messages': <Object>[]},
            },
          });
    final response = await client.send(request);
    final chunks = <String>[];
    await for (final chunk in response.stream.transform(utf8.decoder)) {
      if (chunks.isEmpty) process.kill();
      chunks.add(chunk);
    }
    // The last message of a turn, after all the words.
    expect(chunks.join(), contains('"finishReason":"stop"'));
    client.close();
    expect(await process.exitCode.timeout(const Duration(seconds: 10)), 0);
  }, testOn: '!windows');
}
