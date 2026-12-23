import 'package:conference_contract/conference_contract.dart';
import 'package:conference_server/conference_server.dart';
import 'package:genkit/experimental.dart';
import 'package:genkit/genkit.dart';
import 'package:test/test.dart';

import 'support/scripted_model.dart';

Map<String, dynamic> _session(
  String title,
  String start,
  String end, {
  String day = '20',
}) => {
  'title': title,
  'speakers': ['Ada'],
  'start': '2026-05-${day}T$start',
  'end': '2026-05-${day}T$end',
  'isBreak': false,
};

Map<String, dynamic> _agenda(List<Map<String, dynamic>> talks) => {
  'name': 'Conf',
  'sourceUrl': 'https://conf.example/agenda',
  'talks': talks,
};

void main() {
  late ScriptedModel script;

  AgentChat<ImporterState> chatWith(List<Object> steps) {
    final ai = Genkit();
    script = ScriptedModel(ai, steps);
    return defineImporterAgent(
      ai,
      model: script.model,
      fetcher: PageFetcher(samplePort: 8080),
      askUser: defineAskUser(ai),
    ).chat();
  }

  test('has no tool that reaches personal data', () async {
    await chatWith(['Hi']).send(text: 'Hi');
    expect([
      for (final tool in script.requests.single.tools!) tool.name,
    ], unorderedEquals(['fetchPage', 'publishAgenda', DeviceTools.askUser]));
  });

  test('reads a page and publishes the agenda sorted, with ids', () async {
    final chat = chatWith([
      [
        ('fetchPage', {'url': 'http://localhost:8080/sample/schedule'}),
      ],
      [
        (
          'publishAgenda',
          _agenda([
            _session('Second', '10:00', '10:30'),
            _session('First', '09:00', '09:30'),
          ]),
        ),
      ],
      'Done',
    ]);
    final response = await chat.send(text: 'Import it');

    expect(response.text, 'Done');
    final page = toolOutputs(script.requests[1], 'fetchPage').single as Map;
    expect(
      page['text'],
      contains(sampleConference(DateTime.now()).talks.last.title),
    );
    expect(
      [for (final t in chat.state!.conference!.talks) (t.id, t.title)],
      [('t1', 'First'), ('t2', 'Second')],
    );
  });

  test('adds a second day without changing the ids of the first', () async {
    final day1 = _agenda([_session('A', '09:00', '10:00')]);
    final day2 = {
      ..._agenda([_session('B', '09:00', '10:00', day: '21')]),
      'append': true,
    };
    final chat = chatWith([
      [('publishAgenda', day1)],
      [('publishAgenda', day2)],
      [('publishAgenda', day2)],
      'Done',
    ]);
    await chat.send(text: 'Import it');

    final results = toolOutputs(script.requests.last, 'publishAgenda');
    expect(results[1], {
      'accepted': true,
      'sessionsPerDay': {'2026-05-20': 1, '2026-05-21': 1},
    });
    expect((results[2] as Map)['problems'], [contains('repeated')]);
    expect(
      [for (final t in chat.state!.conference!.talks) (t.id, t.title)],
      [('t1', 'A'), ('t2', 'B')],
    );
  });

  test('a dash in an empty table cell is not a room or a speaker', () async {
    final chat = chatWith([
      [
        (
          'publishAgenda',
          _agenda([
            {
              ..._session('A', '09:00', '10:00'),
              'room': '-',
              'speakers': ['-', 'Ada'],
            },
          ]),
        ),
      ],
      'Done',
    ]);
    await chat.send(text: 'Import it');

    final talk = chat.state!.conference!.talks.single;
    expect(talk.room, isNull);
    expect(talk.speakers, ['Ada']);
  });

  test('starting again replaces the agenda', () async {
    final chat = chatWith([
      [
        ('publishAgenda', _agenda([_session('Old', '09:00', '10:00')])),
      ],
      [
        ('publishAgenda', _agenda([_session('New', '09:00', '10:00')])),
      ],
      'Done',
    ]);
    await chat.send(text: 'Import it');
    expect(chat.state!.conference!.talks.single.title, 'New');
  });

  test('bad input comes back as problems and changes nothing', () async {
    final chat = chatWith([
      [
        ('fetchPage', {'url': 'http://169.254.169.254/'}),
      ],
      [('fetchPage', {})],
      [
        ('publishAgenda', {'name': 'Conf'}),
      ],
      [
        (
          'publishAgenda',
          _agenda([
            _session('Backwards', '10:00', '09:00'),
            _session('No date', 'soon', '09:00'),
          ]),
        ),
      ],
      'Sorry',
    ]);
    final response = await chat.send(text: 'Import it');

    expect(response.text, 'Sorry');
    final last = script.requests.last;
    expect(toolOutputs(last, 'fetchPage'), everyElement(contains('error')));
    final [incomplete as Map, wrong as Map] = toolOutputs(
      last,
      'publishAgenda',
    );
    expect(incomplete['accepted'], isFalse);
    expect(incomplete['problems'], isNotEmpty);
    expect(wrong['problems'], [
      contains('must end after'),
      contains('real dates'),
    ]);
    expect(chat.state?.conference, isNull);
  });

  test('counts the sessions of every day against the limit', () async {
    List<Map<String, dynamic>> day(String day, int count) => [
      for (var i = 0; i < count; i++)
        _session('Talk $i', '09:00', '10:00', day: day),
    ];
    final chat = chatWith([
      [('publishAgenda', _agenda(day('20', 399)))],
      [
        ('publishAgenda', {..._agenda(day('21', 2)), 'append': true}),
      ],
      [
        ('publishAgenda', {..._agenda(day('21', 1)), 'append': true}),
      ],
      'Which day?',
    ]);
    await chat.send(text: 'Import it');
    final [_, tooMany as Map, exact as Map] = toolOutputs(
      script.requests.last,
      'publishAgenda',
    );
    expect(tooMany['problems'], [contains('Ask the person')]);
    expect(exact['accepted'], isTrue);
    expect(chat.state!.conference!.talks, hasLength(400));
  });

  test('refuses an agenda without talks or with endless ones', () async {
    final coffee = {..._session('Coffee', '09:00', '10:00'), 'isBreak': true};
    final endless = {
      ..._session('Endless', '09:00', '10:00'),
      'end': '2026-05-21T09:01',
    };
    final chat = chatWith([
      [
        ('publishAgenda', _agenda([coffee])),
      ],
      [
        ('publishAgenda', _agenda([endless])),
      ],
      'Sorry',
    ]);
    await chat.send(text: 'Import it');
    final [onlyBreaks as Map, tooLong as Map] = toolOutputs(
      script.requests.last,
      'publishAgenda',
    );
    expect(onlyBreaks['problems'], [contains('only breaks')]);
    expect(tooLong['problems'], [contains('more than a day')]);
  });
}
