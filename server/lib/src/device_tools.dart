import 'package:conference_contract/conference_contract.dart';
import 'package:genkit/genkit.dart';

// Tools that only the phone can execute. They have no implementation here: when
// the model calls one, the turn pauses and the request travels to the Flutter
// app, which runs it and resumes.

/// Declares the question tool, which both agents share.
Tool defineAskUser(Genkit ai) => ai.defineInterrupt(
  name: DeviceTools.askUser,
  description:
      'Ask the person to decide something, and wait. They can pick an '
      'option, write their own answer or skip.',
  inputSchema: AskUserInput.$schema,
  outputSchema: AskUserOutput.$schema,
);

/// Declares the tools that read or change what the person keeps on the phone.
List<Tool> definePersonalTools(Genkit ai) => [
  ai.defineInterrupt(
    name: DeviceTools.readMyDay,
    description:
        'Read what only the phone knows: interests and level, favourite talks '
        'and personal commitments.',
    inputSchema: ReadMyDayInput.$schema,
    outputSchema: ReadMyDayOutput.$schema,
  ),
  ai.defineInterrupt(
    name: DeviceTools.updateFavorites,
    description:
        'Star or unstar talks in the app. Runs at once and the person can undo '
        'it.',
    inputSchema: UpdateFavoritesInput.$schema,
    outputSchema: UpdateFavoritesOutput.$schema,
  ),
  ai.defineInterrupt(
    name: DeviceTools.scheduleReminders,
    description:
        'Schedule a notification on the phone before each talk. The person has '
        'to approve it and may refuse.',
    inputSchema: ScheduleRemindersInput.$schema,
    outputSchema: ScheduleRemindersOutput.$schema,
  ),
];
