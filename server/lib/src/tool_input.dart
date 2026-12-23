import 'package:schemantic/schemantic.dart';

/// Describes the JSON object that a tool receives.
///
/// Parsing is deliberately lenient, because a throw there would fail the whole
/// turn. Each tool calls [schemaProblems] and answers with something the model
/// can act on.
SchemanticType<Map<String, dynamic>> objectSchema(
  Map<String, Object?> properties, {
  required List<String> required,
}) => .from(
  jsonSchema: {
    'type': 'object',
    'properties': properties,
    'required': required,
  },
  parse: (json) => json is Map ? json.cast<String, dynamic>() : {},
);

Future<List<String>> schemaProblems(
  SchemanticType<Map<String, dynamic>> schema,
  Map<String, dynamic> input,
) async => [
  for (final error in await schema.validate(input)) error.toErrorString(),
];

/// The answer to a call that broke a rule, so the model can correct itself.
Map<String, dynamic> rejected(List<String> problems) => {
  'accepted': false,
  // The first ones are enough to correct course.
  'problems': problems.take(20).toList(),
};
