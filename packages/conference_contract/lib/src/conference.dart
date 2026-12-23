import 'package:schemantic/schemantic.dart';

part 'conference.g.dart';

/// Reads conference websites. It never sees personal data.
const importerAgentPath = '/api/importer';

/// Plans the day with the person. It never reads websites.
const plannerAgentPath = '/api/planner';

/// Path of the sample conference website served for demos.
const sampleSitePath = '/sample';

@Schema()
abstract class $Talk {
  /// Assigned by the server, unique inside one conference.
  String get id;
  String get title;
  List<String> get speakers;

  /// Conference local time without offset, for example `2026-05-20T09:30`.
  String get start;
  String get end;
  String? get room;
  String? get description;

  /// Breaks, registration and networking are not talks to choose from.
  bool get isBreak;
}

@Schema()
abstract class $Conference {
  String get name;
  String get sourceUrl;

  /// IANA name such as `Europe/Madrid`, when the website makes it clear.
  String? get timeZone;
  List<$Talk> get talks;
}

@Schema()
abstract class $PlannedTalk {
  String get talkId;
  @StringField(description: 'Why this talk fits this person, in one sentence.')
  String get reason;
}

@Schema()
abstract class $DayPlan {
  @StringField(description: 'One or two sentences about the trade-offs made.')
  String get summary;
  List<$PlannedTalk> get talks;
}

/// State of the importer agent: the agenda it has published so far.
@Schema()
abstract class $ImporterState {
  $Conference? get conference;
}

/// State of the planner agent. The app seeds it with the stored conference.
@Schema()
abstract class $PlannerState {
  $Conference? get conference;
  $DayPlan? get plan;
}
