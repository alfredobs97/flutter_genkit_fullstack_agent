import 'package:conference_contract/conference_contract.dart';
import 'package:schemantic/schemantic.dart';

import '../data/conference_store.dart';
import 'activity_log.dart';
import 'chat_items.dart';

/// Lends this device to an agent.
///
/// The server declares these tools but cannot run them. When an agent calls
/// one, its turn pauses and [run] answers. Every tool except askUser wraps
/// something that the UI already does with the same [ConferenceStore].
class DeviceToolRunner {
  DeviceToolRunner(
    this.store, {
    required this.agent,
    required this.allowed,
    required this.show,
    required this.log,
  });

  static const all = {
    DeviceTools.readMyDay,
    DeviceTools.updateFavorites,
    DeviceTools.askUser,
    DeviceTools.scheduleReminders,
  };

  final ConferenceStore store;
  final String agent;

  /// The server decides what an agent may ask for. The app has the last word.
  final Set<String> allowed;
  final void Function(ChatItem item) show;
  final ActivityLog log;

  Future<Map<String, dynamic>> run(String name, Object? input) async {
    if (!allowed.contains(name)) {
      throw DeviceToolException(
        'The $agent asked for "$name", but this app does not offer it that '
        'tool.',
      );
    }
    final output = switch (name) {
      DeviceTools.readMyDay => _readMyDay(),
      DeviceTools.updateFavorites => _updateFavorites(
        await _parse(name, UpdateFavoritesInput.$schema, input),
      ),
      DeviceTools.askUser => await _askUser(
        await _parse(name, AskUserInput.$schema, input),
      ),
      DeviceTools.scheduleReminders => await _scheduleReminders(
        await _parse(name, ScheduleRemindersInput.$schema, input),
      ),
      _ => throw DeviceToolException('This app has no "$name" tool.'),
    };
    _log(Actor.device, name, input: input, output: output);
    return output;
  }

  void _log(Actor actor, String title, {Object? input, Object? output}) => log
      .entries
      .add(ActivityEntry(agent, actor, title, input: input, output: output));

  // SENSE: only this device knows it.
  Map<String, dynamic> _readMyDay() => ReadMyDayOutput(
    aboutMe: store.aboutMe,
    favoriteTalkIds: store.favoriteTalkIds.toList(),
    commitments: store.commitments,
  ).toJson();

  // ACT: runs at once, and the chat offers undo.
  Map<String, dynamic> _updateFavorites(UpdateFavoritesInput input) {
    final change = store.updateFavorites(add: input.add, remove: input.remove);
    if (change.added.isNotEmpty || change.removed.isNotEmpty) {
      show(FavoritesUpdate(change));
    }
    return UpdateFavoritesOutput(
      favoriteTalkIds: store.favoriteTalkIds.toList(),
      unknownIds: change.unknown.toList(),
    ).toJson();
  }

  // ASK: only the person can decide.
  Future<Map<String, dynamic>> _askUser(AskUserInput input) async {
    final question = Question(input);
    show(question);
    // Resumes when a button of `QuestionCard` replies, see
    // ui/assistant/request_cards.dart.
    final answer = await question.answered;
    _log(Actor.you, answer == null ? 'Skipped' : 'Answered "$answer"');
    return AskUserOutput(answer: answer).toJson();
  }

  // APPROVE: nothing happens without a yes.
  Future<Map<String, dynamic>> _scheduleReminders(
    ScheduleRemindersInput input,
  ) async {
    final approval = ReminderApproval(input);
    show(approval);
    // Resumes in the same way, from `ApprovalCard`.
    final approved = await approval.answered;
    _log(Actor.you, approved ? 'Allowed reminders' : 'Denied reminders');
    if (!approved) {
      return ScheduleRemindersOutput(
        approved: false,
        scheduledTalkIds: [],
        problem: 'The person said no.',
      ).toJson();
    }
    final result = await store.scheduleReminders(
      input.talkIds,
      minutesBefore: input.minutesBefore,
    );
    final output = ScheduleRemindersOutput(
      approved: true,
      scheduledTalkIds: result.scheduled,
      problem: result.problem,
    );
    approval.result = output;
    return output.toJson();
  }
}

/// The input was written by a model, so check it against the contract first.
Future<T> _parse<T>(String tool, SchemanticType<T> type, Object? input) async {
  final errors = await type.validate(input);
  if (errors.isNotEmpty) {
    throw DeviceToolException(
      'The agent called "$tool" with invalid input: ${errors.first}',
    );
  }
  return type.parse(input);
}

/// The server and the app disagree about a tool.
class DeviceToolException implements Exception {
  const DeviceToolException(this.message);
  final String message;
}
