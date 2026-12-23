import 'package:conference_contract/conference_contract.dart';
import 'package:genkit/experimental.dart';
import 'package:genkit/genkit.dart';

import 'local_time.dart';
import 'page_fetcher.dart';
import 'tool_input.dart';

/// The agenda travels with every request, so it needs a limit.
const _maxSessions = 400;

/// Defines the tools that find an agenda and save it.
///
/// A mistake is returned as a result, not thrown: an exception would fail the
/// whole turn, while a readable problem lets the model correct itself.
List<Tool> defineImporterTools(Genkit ai, PageFetcher fetcher) => [
  ai.defineTool(
    name: 'fetchPage',
    description:
        'Read one public web page as text, with its links, or a JSON export. '
        'JavaScript is not executed. A long page comes in parts.',
    inputSchema: _fetchPageInput,
    fn: (input, _) async {
      final part = input['part'] is int ? input['part'] as int : 1;
      if (input['url'] case final String url) {
        try {
          return .response((await fetcher.fetch(url, part: part)).toJson());
        } on PageFetchException catch (e) {
          return .response({'error': e.message});
        }
      }
      return .response({'error': 'Pass the "url" of the page.'});
    },
  ),
  ai.defineTool(
    name: 'publishAgenda',
    description:
        'Save sessions in the app. The server assigns their ids. Publish a big '
        'conference one day at a time.',
    inputSchema: _publishAgendaInput,
    fn: (input, _) async {
      final session = ai.currentSession<ImporterState>()!;
      final previous = input['append'] == true
          ? session.getCustom()?.conference
          : null;
      final published = previous?.talks ?? const <Talk>[];

      final problems = await schemaProblems(_publishAgendaInput, input);
      if (problems.isEmpty) _dropPlaceholders(input);
      if (problems.isEmpty) problems.addAll(_agendaProblems(input, published));
      if (problems.isNotEmpty) return .response(rejected(problems));

      final talks = [...published, ..._withIds(input, published.length + 1)];
      session.updateCustom(
        (_) => ImporterState(
          conference: Conference(
            name: previous?.name ?? input['name'] as String,
            sourceUrl: previous?.sourceUrl ?? input['sourceUrl'] as String,
            timeZone: previous?.timeZone ?? input['timeZone'] as String?,
            talks: talks,
          ),
        ),
      );
      final perDay = <String, int>{};
      for (final talk in talks) {
        perDay.update(
          talk.start.substring(0, 10),
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
      return .response({'accepted': true, 'sessionsPerDay': perDay});
    },
  ),
];

/// Models copy the dash of an empty table cell as if it were a name.
void _dropPlaceholders(Map<String, dynamic> input) {
  bool isEmpty(Object? text) => RegExp(r'^[\s\-–—]*$').hasMatch('$text');
  for (final talk in (input['talks'] as List).cast<Map<String, dynamic>>()) {
    if (isEmpty(talk['room'] ?? '')) talk.remove('room');
    talk['speakers'] = [
      for (final speaker in talk['speakers'] as List)
        if (!isEmpty(speaker)) speaker,
    ];
  }
}

String _identity(Object? title, Object? start, Object? room) =>
    '$title|$start|$room';

/// Returns why [input] can't join the [published] sessions, or an empty list.
List<String> _agendaProblems(Map<String, dynamic> input, List<Talk> published) {
  final talks = (input['talks'] as List).cast<Map<String, dynamic>>();
  final source = Uri.tryParse(input['sourceUrl'] as String);
  final seen = {
    for (final talk in published) _identity(talk.title, talk.start, talk.room),
  };
  return [
    if (source == null || !{'http', 'https'}.contains(source.scheme))
      'sourceUrl must be the http or https address of the agenda page.',
    if (talks.every((talk) => talk['isBreak'] == true))
      'There is no talk to choose from, only breaks or nothing. Send a day '
          'that has only breaks in the same call as a day with talks.',
    if (published.length + talks.length > _maxSessions)
      'The app cannot hold more than $_maxSessions sessions. Ask the person '
          'which days or tracks they want.',
    for (final talk in talks)
      if (_talkProblem(talk) case final problem?)
        '"${talk['title']}": $problem'
      else if (!seen.add(_identity(talk['title'], talk['start'], talk['room'])))
        '"${talk['title']}" is repeated at ${talk['start']}.',
  ];
}

String? _talkProblem(Map<String, dynamic> talk) {
  if ((talk['title'] as String).trim().isEmpty) return 'the title is empty.';
  final start = parseLocalTime(talk['start'] as String);
  final end = parseLocalTime(talk['end'] as String);
  if (start == null || end == null) {
    return 'start and end must be real dates like 2026-05-20T09:30, '
        'got ${talk['start']} and ${talk['end']}.';
  }
  if (!end.isAfter(start)) return 'it must end after it starts.';
  if (end.difference(start) > const Duration(hours: 24)) {
    return 'it cannot last more than a day.';
  }
  return null;
}

/// Turns validated [input] into talks with ids in agenda order.
///
/// Ids continue from [firstId], so those of earlier days never change.
List<Talk> _withIds(Map<String, dynamic> input, int firstId) {
  final talks = [...(input['talks'] as List).cast<Map<String, dynamic>>()]
    ..sort(
      (a, b) =>
          '${a['start']}|${a['room']}'.compareTo('${b['start']}|${b['room']}'),
    );
  return [
    for (final (index, talk) in talks.indexed)
      Talk.fromJson({...talk, 'id': 't${firstId + index}'}),
  ];
}

final _fetchPageInput = objectSchema(
  {
    'url': {'type': 'string', 'description': 'Absolute http or https URL.'},
    'part': {
      'type': 'integer',
      'description': 'Part of a long page to read, from 1. Defaults to 1.',
    },
  },
  required: ['url'],
);

/// The contract's conference without the ids, which the model must not choose.
final _publishAgendaInput = objectSchema(
  {
    'append': {
      'type': 'boolean',
      'description':
          'True to add these sessions to the ones already published, for example '
          'the second day. False or omitted to start again.',
    },
    'name': {'type': 'string', 'description': 'Conference name and edition.'},
    'sourceUrl': {
      'type': 'string',
      'description': 'Page where the agenda was found.',
    },
    'timeZone': {
      'type': 'string',
      'description':
          'IANA name such as Europe/Madrid. Omit it when the place is unclear.',
    },
    'talks': {
      'type': 'array',
      'items': {
        'type': 'object',
        'properties': {
          'title': {'type': 'string'},
          'speakers': {
            'type': 'array',
            'items': {'type': 'string'},
          },
          'start': {
            'type': 'string',
            'description':
                'Conference local time without offset, like 2026-05-20T09:30.',
          },
          'end': {'type': 'string', 'description': 'Same format as start.'},
          'room': {'type': 'string', 'description': 'Omit it when unknown.'},
          'description': {
            'type': 'string',
            'description':
                'One or two sentences from the page, with the level.',
          },
          'isBreak': {
            'type': 'boolean',
            'description':
                'True for breaks, meals, registration and networking.',
          },
        },
        'required': ['title', 'speakers', 'start', 'end', 'isBreak'],
      },
    },
  },
  required: ['name', 'sourceUrl', 'talks'],
);
