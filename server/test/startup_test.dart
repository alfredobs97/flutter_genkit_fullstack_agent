import 'dart:io';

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
}
