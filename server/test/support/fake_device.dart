import 'package:conference_contract/conference_contract.dart';
import 'package:genkit/experimental_client.dart';

/// Answers the device tools like the Flutter app does.
class FakeDevice {
  FakeDevice({
    this.aboutMe = '',
    List<String> favorites = const [],
    this.commitments = const [],
    this.allowsReminders = true,
    this.answer = _skip,
  }) : favorites = {...favorites};

  final String aboutMe;
  final Set<String> favorites;
  final List<Commitment> commitments;
  final bool allowsReminders;

  /// Chooses the answer to a question. Null skips it.
  final String? Function(AskUserInput input) answer;

  /// The tools of each pause, in order.
  final pauses = <List<String>>[];
  final questions = <AskUserInput>[];
  final reminders = <String>[];

  static String? _skip(AskUserInput _) => null;

  /// Sends [text] and resumes until nothing is pending.
  Future<AgentResponse<S>> talk<S>(
    AgentApi<S> agent,
    String text, {
    SessionState? state,
  }) async {
    var response = await agent.chat(state: state).send(text: text);
    while (response.interrupts.isNotEmpty) {
      pauses.add([for (final i in response.interrupts) i.name]);
      if (pauses.length > 20) throw StateError('The agent never ends.');
      response = await agent
          .chat(state: response.raw.state)
          .resume(
            respond: [for (final i in response.interrupts) i.respond(run(i))],
          );
    }
    return response;
  }

  Map<String, dynamic> run(AgentInterrupt interrupt) {
    final input = (interrupt.input as Map).cast<String, dynamic>();
    switch (interrupt.name) {
      case DeviceTools.readMyDay:
        return ReadMyDayOutput(
          aboutMe: aboutMe,
          favoriteTalkIds: [...favorites],
          commitments: commitments,
        ).toJson();
      case DeviceTools.askUser:
        final question = AskUserInput.fromJson(input);
        questions.add(question);
        return AskUserOutput(answer: answer(question)).toJson();
      case DeviceTools.updateFavorites:
        final change = UpdateFavoritesInput.fromJson(input);
        favorites
          ..addAll(change.add)
          ..removeAll(change.remove);
        return UpdateFavoritesOutput(
          favoriteTalkIds: [...favorites],
          unknownIds: [],
        ).toJson();
      case DeviceTools.scheduleReminders:
        final asked = ScheduleRemindersInput.fromJson(input).talkIds;
        if (allowsReminders) reminders.addAll(asked);
        return ScheduleRemindersOutput(
          approved: allowsReminders,
          scheduledTalkIds: allowsReminders ? asked : [],
          problem: allowsReminders ? null : 'The person said no.',
        ).toJson();
      default:
        throw StateError('Unknown device tool ${interrupt.name}');
    }
  }
}
