// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_tools.dart';

// **************************************************************************
// SchemaGenerator
// **************************************************************************

base class Commitment {
  /// Creates a [Commitment] from a JSON map.
  factory Commitment.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  Commitment._(this._json);

  Commitment({
    required String title,
    required String start,
    required String end,
  }) {
    _json = {'title': title, 'start': start, 'end': end};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [Commitment].
  static const SchemanticType<Commitment> $schema = _CommitmentTypeFactory();

  String get title {
    return _json['title'] as String;
  }

  set title(String value) {
    _json['title'] = value;
  }

  /// Conference local time without offset.
  String get start {
    return _json['start'] as String;
  }

  /// Conference local time without offset.
  set start(String value) {
    _json['start'] = value;
  }

  String get end {
    return _json['end'] as String;
  }

  set end(String value) {
    _json['end'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [Commitment] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _CommitmentTypeFactory extends SchemanticType<Commitment> {
  const _CommitmentTypeFactory();

  @override
  Commitment parse(Object? json) {
    return Commitment._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'Commitment',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'title': <String, Object?>{'type': 'string'},
        'start': <String, Object?>{'type': 'string'},
        'end': <String, Object?>{'type': 'string'},
      },
      'required': ['title', 'start', 'end'],
    },
    dependencies: [],
  );
}

/// SENSE: private data that only lives on the device.
base class ReadMyDayInput {
  /// Creates a [ReadMyDayInput] from a JSON map.
  factory ReadMyDayInput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ReadMyDayInput._(this._json);

  ReadMyDayInput() {
    _json = {};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [ReadMyDayInput].
  static const SchemanticType<ReadMyDayInput> $schema =
      _ReadMyDayInputTypeFactory();

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [ReadMyDayInput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ReadMyDayInputTypeFactory extends SchemanticType<ReadMyDayInput> {
  const _ReadMyDayInputTypeFactory();

  @override
  ReadMyDayInput parse(Object? json) {
    return ReadMyDayInput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ReadMyDayInput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{},
    },
    dependencies: [],
  );
}

base class ReadMyDayOutput {
  /// Creates a [ReadMyDayOutput] from a JSON map.
  factory ReadMyDayOutput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ReadMyDayOutput._(this._json);

  ReadMyDayOutput({
    required String aboutMe,
    required List<String> favoriteTalkIds,
    required List<Commitment> commitments,
  }) {
    _json = {
      'aboutMe': aboutMe,
      'favoriteTalkIds': favoriteTalkIds,
      'commitments': commitments.map((e) => e.toJson()).toList(),
    };
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [ReadMyDayOutput].
  static const SchemanticType<ReadMyDayOutput> $schema =
      _ReadMyDayOutputTypeFactory();

  String get aboutMe {
    return _json['aboutMe'] as String;
  }

  set aboutMe(String value) {
    _json['aboutMe'] = value;
  }

  List<String> get favoriteTalkIds {
    return (_json['favoriteTalkIds'] as List).cast<String>();
  }

  set favoriteTalkIds(List<String> value) {
    _json['favoriteTalkIds'] = value;
  }

  List<Commitment> get commitments {
    return (_json['commitments'] as List)
        .map((e) => Commitment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  set commitments(List<Commitment> value) {
    _json['commitments'] = value.map((e) => e.toJson()).toList();
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [ReadMyDayOutput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ReadMyDayOutputTypeFactory extends SchemanticType<ReadMyDayOutput> {
  const _ReadMyDayOutputTypeFactory();

  @override
  ReadMyDayOutput parse(Object? json) {
    return ReadMyDayOutput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ReadMyDayOutput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'aboutMe': <String, Object?>{
          'type': 'string',
          'description': 'Interests and level, in the words of the person.',
        },
        'favoriteTalkIds': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
        'commitments': <String, Object?>{
          'type': 'array',
          'description': 'Personal events the plan must respect.',
          'items': <String, Object?>{r'$ref': r'#/$defs/Commitment'},
        },
      },
      'required': ['aboutMe', 'favoriteTalkIds', 'commitments'],
    },
    dependencies: [Commitment.$schema],
  );
}

/// ACT: runs at once, and the app offers undo.
base class UpdateFavoritesInput {
  /// Creates a [UpdateFavoritesInput] from a JSON map.
  factory UpdateFavoritesInput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  UpdateFavoritesInput._(this._json);

  UpdateFavoritesInput({
    required List<String> add,
    required List<String> remove,
  }) {
    _json = {'add': add, 'remove': remove};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [UpdateFavoritesInput].
  static const SchemanticType<UpdateFavoritesInput> $schema =
      _UpdateFavoritesInputTypeFactory();

  List<String> get add {
    return (_json['add'] as List).cast<String>();
  }

  set add(List<String> value) {
    _json['add'] = value;
  }

  List<String> get remove {
    return (_json['remove'] as List).cast<String>();
  }

  set remove(List<String> value) {
    _json['remove'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [UpdateFavoritesInput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _UpdateFavoritesInputTypeFactory
    extends SchemanticType<UpdateFavoritesInput> {
  const _UpdateFavoritesInputTypeFactory();

  @override
  UpdateFavoritesInput parse(Object? json) {
    return UpdateFavoritesInput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'UpdateFavoritesInput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'add': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
        'remove': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
      },
      'required': ['add', 'remove'],
    },
    dependencies: [],
  );
}

base class UpdateFavoritesOutput {
  /// Creates a [UpdateFavoritesOutput] from a JSON map.
  factory UpdateFavoritesOutput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  UpdateFavoritesOutput._(this._json);

  UpdateFavoritesOutput({
    required List<String> favoriteTalkIds,
    required List<String> unknownIds,
  }) {
    _json = {'favoriteTalkIds': favoriteTalkIds, 'unknownIds': unknownIds};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [UpdateFavoritesOutput].
  static const SchemanticType<UpdateFavoritesOutput> $schema =
      _UpdateFavoritesOutputTypeFactory();

  List<String> get favoriteTalkIds {
    return (_json['favoriteTalkIds'] as List).cast<String>();
  }

  set favoriteTalkIds(List<String> value) {
    _json['favoriteTalkIds'] = value;
  }

  List<String> get unknownIds {
    return (_json['unknownIds'] as List).cast<String>();
  }

  set unknownIds(List<String> value) {
    _json['unknownIds'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [UpdateFavoritesOutput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _UpdateFavoritesOutputTypeFactory
    extends SchemanticType<UpdateFavoritesOutput> {
  const _UpdateFavoritesOutputTypeFactory();

  @override
  UpdateFavoritesOutput parse(Object? json) {
    return UpdateFavoritesOutput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'UpdateFavoritesOutput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'favoriteTalkIds': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
        'unknownIds': <String, Object?>{
          'type': 'array',
          'description': 'Ids that do not exist in the agenda.',
          'items': <String, Object?>{'type': 'string'},
        },
      },
      'required': ['favoriteTalkIds', 'unknownIds'],
    },
    dependencies: [],
  );
}

/// ASK: waits for a decision that only the person can make.
base class AskUserInput {
  /// Creates a [AskUserInput] from a JSON map.
  factory AskUserInput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  AskUserInput._(this._json);

  AskUserInput({required String question, required List<String> options}) {
    _json = {'question': question, 'options': options};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [AskUserInput].
  static const SchemanticType<AskUserInput> $schema =
      _AskUserInputTypeFactory();

  String get question {
    return _json['question'] as String;
  }

  set question(String value) {
    _json['question'] = value;
  }

  List<String> get options {
    return (_json['options'] as List).cast<String>();
  }

  set options(List<String> value) {
    _json['options'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [AskUserInput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _AskUserInputTypeFactory extends SchemanticType<AskUserInput> {
  const _AskUserInputTypeFactory();

  @override
  AskUserInput parse(Object? json) {
    return AskUserInput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'AskUserInput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'question': <String, Object?>{'type': 'string'},
        'options': <String, Object?>{
          'type': 'array',
          'description': 'Two to four short answers to choose from.',
          'items': <String, Object?>{'type': 'string'},
        },
      },
      'required': ['question', 'options'],
    },
    dependencies: [],
  );
}

base class AskUserOutput {
  /// Creates a [AskUserOutput] from a JSON map.
  factory AskUserOutput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  AskUserOutput._(this._json);

  AskUserOutput({String? answer}) {
    _json = {'answer': ?answer};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [AskUserOutput].
  static const SchemanticType<AskUserOutput> $schema =
      _AskUserOutputTypeFactory();

  String? get answer {
    return _json['answer'] as String?;
  }

  set answer(String? value) {
    if (value == null) {
      _json.remove('answer');
    } else {
      _json['answer'] = value;
    }
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [AskUserOutput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _AskUserOutputTypeFactory extends SchemanticType<AskUserOutput> {
  const _AskUserOutputTypeFactory();

  @override
  AskUserOutput parse(Object? json) {
    return AskUserOutput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'AskUserOutput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'answer': <String, Object?>{
          'type': 'string',
          'description': 'Chosen option or free text. Null when skipped.',
        },
      },
    },
    dependencies: [],
  );
}

/// APPROVE: the person decides whether the tool may run.
base class ScheduleRemindersInput {
  /// Creates a [ScheduleRemindersInput] from a JSON map.
  factory ScheduleRemindersInput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ScheduleRemindersInput._(this._json);

  ScheduleRemindersInput({
    required List<String> talkIds,
    required int minutesBefore,
  }) {
    _json = {'talkIds': talkIds, 'minutesBefore': minutesBefore};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [ScheduleRemindersInput].
  static const SchemanticType<ScheduleRemindersInput> $schema =
      _ScheduleRemindersInputTypeFactory();

  List<String> get talkIds {
    return (_json['talkIds'] as List).cast<String>();
  }

  set talkIds(List<String> value) {
    _json['talkIds'] = value;
  }

  int get minutesBefore {
    return (_json['minutesBefore'] as num).toInt();
  }

  set minutesBefore(int value) {
    _json['minutesBefore'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [ScheduleRemindersInput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ScheduleRemindersInputTypeFactory
    extends SchemanticType<ScheduleRemindersInput> {
  const _ScheduleRemindersInputTypeFactory();

  @override
  ScheduleRemindersInput parse(Object? json) {
    return ScheduleRemindersInput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ScheduleRemindersInput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'talkIds': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
        'minutesBefore': <String, Object?>{
          'type': 'integer',
          'minimum': 0,
          'maximum': 60,
        },
      },
      'required': ['talkIds', 'minutesBefore'],
    },
    dependencies: [],
  );
}

base class ScheduleRemindersOutput {
  /// Creates a [ScheduleRemindersOutput] from a JSON map.
  factory ScheduleRemindersOutput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ScheduleRemindersOutput._(this._json);

  ScheduleRemindersOutput({
    required bool approved,
    required List<String> scheduledTalkIds,
    String? problem,
  }) {
    _json = {
      'approved': approved,
      'scheduledTalkIds': scheduledTalkIds,
      'problem': ?problem,
    };
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [ScheduleRemindersOutput].
  static const SchemanticType<ScheduleRemindersOutput> $schema =
      _ScheduleRemindersOutputTypeFactory();

  bool get approved {
    return _json['approved'] as bool;
  }

  set approved(bool value) {
    _json['approved'] = value;
  }

  List<String> get scheduledTalkIds {
    return (_json['scheduledTalkIds'] as List).cast<String>();
  }

  set scheduledTalkIds(List<String> value) {
    _json['scheduledTalkIds'] = value;
  }

  String? get problem {
    return _json['problem'] as String?;
  }

  set problem(String? value) {
    if (value == null) {
      _json.remove('problem');
    } else {
      _json['problem'] = value;
    }
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [ScheduleRemindersOutput] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ScheduleRemindersOutputTypeFactory
    extends SchemanticType<ScheduleRemindersOutput> {
  const _ScheduleRemindersOutputTypeFactory();

  @override
  ScheduleRemindersOutput parse(Object? json) {
    return ScheduleRemindersOutput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ScheduleRemindersOutput',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'approved': <String, Object?>{'type': 'boolean'},
        'scheduledTalkIds': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
        'problem': <String, Object?>{
          'type': 'string',
          'description': 'Why some or all reminders were not scheduled.',
        },
      },
      'required': ['approved', 'scheduledTalkIds'],
    },
    dependencies: [],
  );
}
