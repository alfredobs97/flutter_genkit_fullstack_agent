import 'package:conference_contract/conference_contract.dart';
import 'package:conference_server/conference_server.dart';
import 'package:genkit/experimental.dart';
import 'package:genkit/genkit.dart';
import 'package:test/test.dart';

import 'support/scripted_model.dart';
import 'support/test_conference.dart';

void main() {
  late ScriptedModel script;

  AgentChat<PlannerState> chatWith(List<Object> steps, {PlannerState? state}) {
    final ai = Genkit();
    script = ScriptedModel(ai, steps);
    return definePlannerAgent(
      ai,
      model: script.model,
      askUser: defineAskUser(ai),
    ).chat(state: state == null ? null : SessionState(custom: state.toJson()));
  }

  test('has no tool that reads websites', () async {
    await chatWith(['Hi']).send(text: 'Hi');
    expect(
      [for (final tool in script.requests.single.tools!) tool.name],
      unorderedEquals([
        'getAgenda',
        'proposePlan',
        DeviceTools.readMyDay,
        DeviceTools.updateFavorites,
        DeviceTools.askUser,
        DeviceTools.scheduleReminders,
      ]),
    );
  });

  test('explains that there is no agenda yet', () async {
    final chat = chatWith([
      [('getAgenda', {})],
      [
        ('proposePlan', {'summary': 'x', 'talks': [], 'commitments': []}),
      ],
      'Import one first',
    ]);
    await chat.send(text: 'Plan');
    final last = script.requests.last;
    expect(toolOutputs(last, 'getAgenda').single, contains('error'));
    expect(
      toolOutputs(last, 'proposePlan').single,
      containsPair('accepted', false),
    );
  });

  test('a clashing plan is refused, then fixed', () async {
    Map<String, dynamic> plan(List<String> ids) => {
      'summary': 'Agents first',
      'talks': [
        for (final id in ids) {'talkId': id, 'reason': 'Fits'},
      ],
      'commitments': <Object>[],
    };
    final chat = chatWith([
      [
        ('proposePlan', plan(['t2', 't3'])),
      ],
      [
        ('proposePlan', plan(['t2'])),
      ],
      'Ready',
    ], state: PlannerState(conference: testConference()));
    await chat.send(text: 'Plan');

    final [refused as Map, accepted as Map] = toolOutputs(
      script.requests.last,
      'proposePlan',
    );
    expect(refused['problems'], [contains('overlaps')]);
    expect(accepted['accepted'], isTrue);
    expect(chat.state!.plan!.talks.single.talkId, 't2');
    expect(chat.state!.conference!.talks, hasLength(7));
  });
}
