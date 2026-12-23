import 'dart:io';

import 'package:conference_server/conference_server.dart';
import 'package:test/test.dart';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('env_test'));
  tearDown(() => folder.deleteSync(recursive: true));

  test('reads the file, and the real environment wins', () {
    final file = File('${folder.path}/.env')
      ..writeAsStringSync('# note\nKEY="abc=="\nexport PORT=1\n\nMODEL=a\n');
    expect(readEnvironment(file, environment: {'MODEL': 'b'}), {
      'KEY': 'abc==',
      'PORT': '1',
      'MODEL': 'b',
    });
  });

  test('ignores comments and empty values', () {
    final file = File('${folder.path}/.env')
      ..writeAsStringSync(
        'A=abc # note\n'
        'B=a#b\n'
        'C="x # y" # note\n'
        "D='q'\n"
        'E=\n'
        'F= # note\n'
        'G=file\n',
      );
    expect(readEnvironment(file, environment: {'G': '', 'H': ''}), {
      'A': 'abc',
      'B': 'a#b',
      'C': 'x # y',
      'D': 'q',
      'G': 'file',
    });
  });

  test('works without a file', () {
    final file = File('${folder.path}/.env');
    expect(readEnvironment(file, environment: {'A': '1'}), {'A': '1'});
  });
}
