import 'package:conference_contract/conference_contract.dart';
import 'package:genkit/experimental.dart';
import 'package:genkit/genkit.dart';

import '../tool_input.dart';
import 'plan_checker.dart';

/// Defines the tools that read the agenda and check a plan against it.
List<Tool> definePlannerTools(Genkit ai) => [
  ai.defineTool(
    name: 'getAgenda',
    description:
        'Read the conference in the app, with talk ids, and the current plan.',
    fn: (_, _) async {
      final state = ai.currentSession<PlannerState>()!.getCustom();
      if (state?.conference == null) {
        return .response({
          'error': 'There is no agenda yet. The person has to import one.',
        });
      }
      return .response(state!.toJson());
    },
  ),
  ai.defineTool(
    name: 'proposePlan',
    description:
        'Check a plan for the day and show it in the app. Returns the problems '
        'to fix when talks overlap each other or a commitment.',
    inputSchema: _proposePlanInput,
    fn: (input, _) async {
      final session = ai.currentSession<PlannerState>()!;
      final conference = session.getCustom()?.conference;
      if (conference == null) {
        return .response(rejected(['There is no agenda yet.']));
      }
      final problems = await schemaProblems(_proposePlanInput, input);
      if (problems.isNotEmpty) return .response(rejected(problems));

      final plan = DayPlan.fromJson({
        'summary': input['summary'],
        'talks': input['talks'],
      });
      problems.addAll(
        findPlanProblems(
          conference,
          plan.talks,
          commitments: [
            for (final json in input['commitments'] as List)
              Commitment.fromJson((json as Map).cast()),
          ],
        ),
      );
      if (problems.isNotEmpty) return .response(rejected(problems));

      session.updateCustom(
        (_) => PlannerState(conference: conference, plan: plan),
      );
      return .response({'accepted': true});
    },
  ),
];

final _proposePlanInput = objectSchema(
  {
    'summary': {
      'type': 'string',
      'description': 'One or two sentences about the trade-offs made.',
    },
    'talks': {'type': 'array', 'items': PlannedTalk.$schema.jsonSchema()},
    'commitments': {
      'type': 'array',
      'description':
          'Every commitment from readMyDay and any limit the person mentioned. '
          'Empty when there are none.',
      'items': Commitment.$schema.jsonSchema(),
    },
  },
  required: ['summary', 'talks', 'commitments'],
);
