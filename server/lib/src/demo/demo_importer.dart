import 'package:conference_contract/conference_contract.dart';

import '../sample_site.dart';
import 'demo_model.dart';

const _dayQuestion = 'Which day do you want to import?';

/// Imports the sample website, and nothing else.
DemoStep importerStep(DemoTurn turn) {
  final address = RegExp(r'https?://\S+').firstMatch(turn.text)?[0];
  final url = address == null ? null : Uri.tryParse(address);
  if (url == null || !isSampleUrl(url)) {
    return say(
      'I can only import the sample website of this server, for example '
      'http://localhost:8080$sampleSitePath. Start the server with a Gemini key '
      'to import real conferences.',
    );
  }

  final pages = turn.outputsOf('fetchPage');
  if (pages.isEmpty) {
    return call('Opening the website.', [
      ('fetchPage', {'url': '$url'}),
    ]);
  }
  final page = pages.last;
  if (page['error'] case final error?) {
    return say('I could not read that page. $error');
  }

  final text = page['text'] as String;
  final sessions = _readSessions(text);
  if (sessions.isEmpty) {
    final links = (page['links'] as List).cast<Map<dynamic, dynamic>>();
    final link = links
        .where((link) => '${link['label']}'.toLowerCase().contains('program'))
        .firstOrNull;
    if (link == null || pages.length > 1) {
      return say('I did not find any session with times.');
    }
    return call('The agenda is not here. Following "${link['label']}".', [
      ('fetchPage', {'url': link['url']}),
    ]);
  }

  var days = {for (final s in sessions) dayOf(s['start'] as String)}.toList();
  if (days.length > 1) {
    final answer = turn.answerTo(_dayQuestion);
    if (answer == null) {
      return call('This conference has ${days.length} days.', [
        (
          DeviceTools.askUser,
          {
            'question': _dayQuestion,
            'options': [
              'All days',
              for (final day in days.take(3)) dayLabel(days, day),
            ],
          },
        ),
      ]);
    }
    if (findDay(answer.text, days) case final day?) days = [day];
  }

  final published = turn.outputsOf('publishAgenda');
  if (published.isNotEmpty && published.last['accepted'] != true) {
    return say('The agenda was refused. ${problemsIn(published.last)}');
  }
  if (published.length < days.length) {
    final day = days[published.length];
    return call('Saving $day.', [
      (
        'publishAgenda',
        {
          'append': published.isNotEmpty,
          'name': (page['title'] as String).split(' | ').last,
          'sourceUrl': page['url'],
          'timeZone': ?RegExp(r'Time zone: (\S+)').firstMatch(text)?[1],
          'talks': [
            for (final session in sessions)
              if (dayOf(session['start'] as String) == day) session,
          ],
        },
      ),
    ]);
  }

  final perDay = published.last['sessionsPerDay'] as Map;
  final total = perDay.values.fold<int>(0, (sum, n) => sum + (n as int));
  return say(
    'Imported $total sessions'
    '${days.length > 1 ? ' over ${days.length} days' : ''}. '
    'Review them before you open the conference.',
  );
}

/// Reads the table of the sample website, one row per session:
/// `09:00 - 09:40 | Talk | Main Stage | Title / Description | Speaker, Speaker`.
List<Map<String, dynamic>> _readSessions(String text) {
  final sessions = <Map<String, dynamic>>[];
  var day = '';
  for (final line in text.split('\n')) {
    if (RegExp(r'^## (\d{4}-\d\d-\d\d)$').firstMatch(line) case final match?) {
      day = match[1]!;
    }
    if (line.split(' | ') case [
      final time,
      final type && ('Talk' || 'Break'),
      final room,
      final session,
      final speakers,
    ]) {
      final [start, end] = time.split(' - ');
      final [title, ...description] = session.split(' / ');
      sessions.add({
        'title': title,
        'speakers': speakers == '-' ? <String>[] : speakers.split(', '),
        'start': '${day}T$start',
        'end': '${day}T$end',
        if (room != '-') 'room': room,
        if (description.isNotEmpty) 'description': description.join(' / '),
        'isBreak': type == 'Break',
      });
    }
  }
  return sessions;
}
