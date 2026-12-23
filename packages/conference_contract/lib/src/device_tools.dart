import 'package:schemantic/schemantic.dart';

part 'device_tools.g.dart';

/// Tools the server declares and the Flutter app executes.
///
/// All except [askUser] wrap something the UI already does.
abstract final class DeviceTools {
  static const readMyDay = 'readMyDay';
  static const updateFavorites = 'updateFavorites';
  static const askUser = 'askUser';
  static const scheduleReminders = 'scheduleReminders';
}

@Schema()
abstract class $Commitment {
  String get title;

  /// Conference local time without offset.
  String get start;
  String get end;
}

/// SENSE: private data that only lives on the device.
@Schema()
abstract class $ReadMyDayInput {}

@Schema()
abstract class $ReadMyDayOutput {
  @StringField(description: 'Interests and level, in the words of the person.')
  String get aboutMe;
  List<String> get favoriteTalkIds;
  @Field(description: 'Personal events the plan must respect.')
  List<$Commitment> get commitments;
}

/// ACT: runs at once, and the app offers undo.
@Schema()
abstract class $UpdateFavoritesInput {
  List<String> get add;
  List<String> get remove;
}

@Schema()
abstract class $UpdateFavoritesOutput {
  List<String> get favoriteTalkIds;
  @Field(description: 'Ids that do not exist in the agenda.')
  List<String> get unknownIds;
}

/// ASK: waits for a decision that only the person can make.
@Schema()
abstract class $AskUserInput {
  String get question;
  @Field(description: 'Two to four short answers to choose from.')
  List<String> get options;
}

@Schema()
abstract class $AskUserOutput {
  @StringField(description: 'Chosen option or free text. Null when skipped.')
  String? get answer;
}

/// APPROVE: the person decides whether the tool may run.
@Schema()
abstract class $ScheduleRemindersInput {
  List<String> get talkIds;
  @IntegerField(minimum: 0, maximum: 60)
  int get minutesBefore;
}

@Schema()
abstract class $ScheduleRemindersOutput {
  bool get approved;
  List<String> get scheduledTalkIds;
  @StringField(description: 'Why some or all reminders were not scheduled.')
  String? get problem;
}
