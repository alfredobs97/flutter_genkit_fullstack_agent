// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conference.dart';

// **************************************************************************
// SchemaGenerator
// **************************************************************************

base class Talk {
  /// Creates a [Talk] from a JSON map.
  factory Talk.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  Talk._(this._json);

  Talk({
    required String id,
    required String title,
    required List<String> speakers,
    required String start,
    required String end,
    String? room,
    String? description,
    required bool isBreak,
  }) {
    _json = {
      'id': id,
      'title': title,
      'speakers': speakers,
      'start': start,
      'end': end,
      'room': ?room,
      'description': ?description,
      'isBreak': isBreak,
    };
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [Talk].
  static const SchemanticType<Talk> $schema = _TalkTypeFactory();

  /// Assigned by the server, unique inside one conference.
  String get id {
    return _json['id'] as String;
  }

  /// Assigned by the server, unique inside one conference.
  set id(String value) {
    _json['id'] = value;
  }

  String get title {
    return _json['title'] as String;
  }

  set title(String value) {
    _json['title'] = value;
  }

  List<String> get speakers {
    return (_json['speakers'] as List).cast<String>();
  }

  set speakers(List<String> value) {
    _json['speakers'] = value;
  }

  /// Conference local time without offset, for example `2026-05-20T09:30`.
  String get start {
    return _json['start'] as String;
  }

  /// Conference local time without offset, for example `2026-05-20T09:30`.
  set start(String value) {
    _json['start'] = value;
  }

  String get end {
    return _json['end'] as String;
  }

  set end(String value) {
    _json['end'] = value;
  }

  String? get room {
    return _json['room'] as String?;
  }

  set room(String? value) {
    if (value == null) {
      _json.remove('room');
    } else {
      _json['room'] = value;
    }
  }

  String? get description {
    return _json['description'] as String?;
  }

  set description(String? value) {
    if (value == null) {
      _json.remove('description');
    } else {
      _json['description'] = value;
    }
  }

  /// Breaks, registration and networking are not talks to choose from.
  bool get isBreak {
    return _json['isBreak'] as bool;
  }

  /// Breaks, registration and networking are not talks to choose from.
  set isBreak(bool value) {
    _json['isBreak'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [Talk] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _TalkTypeFactory extends SchemanticType<Talk> {
  const _TalkTypeFactory();

  @override
  Talk parse(Object? json) {
    return Talk._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'Talk',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'id': <String, Object?>{'type': 'string'},
        'title': <String, Object?>{'type': 'string'},
        'speakers': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
        'start': <String, Object?>{'type': 'string'},
        'end': <String, Object?>{'type': 'string'},
        'room': <String, Object?>{'type': 'string'},
        'description': <String, Object?>{'type': 'string'},
        'isBreak': <String, Object?>{'type': 'boolean'},
      },
      'required': ['id', 'title', 'speakers', 'start', 'end', 'isBreak'],
    },
    dependencies: [],
  );
}

base class Conference {
  /// Creates a [Conference] from a JSON map.
  factory Conference.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  Conference._(this._json);

  Conference({
    required String name,
    required String sourceUrl,
    String? timeZone,
    required List<Talk> talks,
  }) {
    _json = {
      'name': name,
      'sourceUrl': sourceUrl,
      'timeZone': ?timeZone,
      'talks': talks.map((e) => e.toJson()).toList(),
    };
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [Conference].
  static const SchemanticType<Conference> $schema = _ConferenceTypeFactory();

  String get name {
    return _json['name'] as String;
  }

  set name(String value) {
    _json['name'] = value;
  }

  String get sourceUrl {
    return _json['sourceUrl'] as String;
  }

  set sourceUrl(String value) {
    _json['sourceUrl'] = value;
  }

  /// IANA name such as `Europe/Madrid`, when the website makes it clear.
  String? get timeZone {
    return _json['timeZone'] as String?;
  }

  /// IANA name such as `Europe/Madrid`, when the website makes it clear.
  set timeZone(String? value) {
    if (value == null) {
      _json.remove('timeZone');
    } else {
      _json['timeZone'] = value;
    }
  }

  List<Talk> get talks {
    return (_json['talks'] as List)
        .map((e) => Talk.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  set talks(List<Talk> value) {
    _json['talks'] = value.map((e) => e.toJson()).toList();
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [Conference] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ConferenceTypeFactory extends SchemanticType<Conference> {
  const _ConferenceTypeFactory();

  @override
  Conference parse(Object? json) {
    return Conference._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'Conference',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'name': <String, Object?>{'type': 'string'},
        'sourceUrl': <String, Object?>{'type': 'string'},
        'timeZone': <String, Object?>{'type': 'string'},
        'talks': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{r'$ref': r'#/$defs/Talk'},
        },
      },
      'required': ['name', 'sourceUrl', 'talks'],
    },
    dependencies: [Talk.$schema],
  );
}

base class PlannedTalk {
  /// Creates a [PlannedTalk] from a JSON map.
  factory PlannedTalk.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  PlannedTalk._(this._json);

  PlannedTalk({required String talkId, required String reason}) {
    _json = {'talkId': talkId, 'reason': reason};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [PlannedTalk].
  static const SchemanticType<PlannedTalk> $schema = _PlannedTalkTypeFactory();

  String get talkId {
    return _json['talkId'] as String;
  }

  set talkId(String value) {
    _json['talkId'] = value;
  }

  String get reason {
    return _json['reason'] as String;
  }

  set reason(String value) {
    _json['reason'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [PlannedTalk] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _PlannedTalkTypeFactory extends SchemanticType<PlannedTalk> {
  const _PlannedTalkTypeFactory();

  @override
  PlannedTalk parse(Object? json) {
    return PlannedTalk._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'PlannedTalk',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'talkId': <String, Object?>{'type': 'string'},
        'reason': <String, Object?>{
          'type': 'string',
          'description': 'Why this talk fits this person, in one sentence.',
        },
      },
      'required': ['talkId', 'reason'],
    },
    dependencies: [],
  );
}

base class DayPlan {
  /// Creates a [DayPlan] from a JSON map.
  factory DayPlan.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  DayPlan._(this._json);

  DayPlan({required String summary, required List<PlannedTalk> talks}) {
    _json = {
      'summary': summary,
      'talks': talks.map((e) => e.toJson()).toList(),
    };
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [DayPlan].
  static const SchemanticType<DayPlan> $schema = _DayPlanTypeFactory();

  String get summary {
    return _json['summary'] as String;
  }

  set summary(String value) {
    _json['summary'] = value;
  }

  List<PlannedTalk> get talks {
    return (_json['talks'] as List)
        .map((e) => PlannedTalk.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  set talks(List<PlannedTalk> value) {
    _json['talks'] = value.map((e) => e.toJson()).toList();
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [DayPlan] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _DayPlanTypeFactory extends SchemanticType<DayPlan> {
  const _DayPlanTypeFactory();

  @override
  DayPlan parse(Object? json) {
    return DayPlan._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'DayPlan',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'summary': <String, Object?>{
          'type': 'string',
          'description': 'One or two sentences about the trade-offs made.',
        },
        'talks': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{r'$ref': r'#/$defs/PlannedTalk'},
        },
      },
      'required': ['summary', 'talks'],
    },
    dependencies: [PlannedTalk.$schema],
  );
}

/// State of the importer agent: the agenda it has published so far.
base class ImporterState {
  /// Creates a [ImporterState] from a JSON map.
  factory ImporterState.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ImporterState._(this._json);

  ImporterState({Conference? conference}) {
    _json = {'conference': ?conference?.toJson()};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [ImporterState].
  static const SchemanticType<ImporterState> $schema =
      _ImporterStateTypeFactory();

  Conference? get conference {
    return _json['conference'] == null
        ? null
        : Conference.fromJson(_json['conference'] as Map<String, dynamic>);
  }

  set conference(Conference? value) {
    if (value == null) {
      _json.remove('conference');
    } else {
      _json['conference'] = value.toJson();
    }
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [ImporterState] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ImporterStateTypeFactory extends SchemanticType<ImporterState> {
  const _ImporterStateTypeFactory();

  @override
  ImporterState parse(Object? json) {
    return ImporterState._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ImporterState',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'conference': <String, Object?>{r'$ref': r'#/$defs/Conference'},
      },
    },
    dependencies: [Conference.$schema],
  );
}

/// State of the planner agent. The app seeds it with the stored conference.
base class PlannerState {
  /// Creates a [PlannerState] from a JSON map.
  factory PlannerState.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  PlannerState._(this._json);

  PlannerState({Conference? conference, DayPlan? plan}) {
    _json = {'conference': ?conference?.toJson(), 'plan': ?plan?.toJson()};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [PlannerState].
  static const SchemanticType<PlannerState> $schema =
      _PlannerStateTypeFactory();

  Conference? get conference {
    return _json['conference'] == null
        ? null
        : Conference.fromJson(_json['conference'] as Map<String, dynamic>);
  }

  set conference(Conference? value) {
    if (value == null) {
      _json.remove('conference');
    } else {
      _json['conference'] = value.toJson();
    }
  }

  DayPlan? get plan {
    return _json['plan'] == null
        ? null
        : DayPlan.fromJson(_json['plan'] as Map<String, dynamic>);
  }

  set plan(DayPlan? value) {
    if (value == null) {
      _json.remove('plan');
    } else {
      _json['plan'] = value.toJson();
    }
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [PlannerState] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _PlannerStateTypeFactory extends SchemanticType<PlannerState> {
  const _PlannerStateTypeFactory();

  @override
  PlannerState parse(Object? json) {
    return PlannerState._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'PlannerState',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'conference': <String, Object?>{r'$ref': r'#/$defs/Conference'},
        'plan': <String, Object?>{r'$ref': r'#/$defs/DayPlan'},
      },
    },
    dependencies: [Conference.$schema, DayPlan.$schema],
  );
}
