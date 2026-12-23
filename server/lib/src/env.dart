import 'dart:io';

/// `NAME=value`, with optional quotes and an optional comment after a space.
final _assignment = RegExp(
  r'''^\s*(?:export\s+)?(\w+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s#].*?)|)\s*(?:\s#.*)?$''',
);

/// The environment, plus the assignments in the file [dotEnv] when it exists.
///
/// Real environment variables win over the file. Empty values count as absent.
Map<String, String> readEnvironment(
  File dotEnv, {
  Map<String, String>? environment,
}) {
  final values = <String, String>{};
  if (dotEnv.existsSync()) {
    for (final line in dotEnv.readAsLinesSync()) {
      if (_assignment.firstMatch(line) case final match?) {
        values[match[1]!] = match[2] ?? match[3] ?? match[4] ?? '';
      }
    }
  }
  for (final MapEntry(:key, :value)
      in (environment ?? Platform.environment).entries) {
    if (value.isNotEmpty) values[key] = value;
  }
  return values..removeWhere((_, value) => value.isEmpty);
}
