import 'dart:convert';
import 'dart:io';

import 'package:conference_contract/conference_contract.dart';

import 'web/public_address.dart';

/// Whether [url] points to the sample website, seen from this computer, an
/// emulator or a phone in the same network.
bool isSampleUrl(Uri url) {
  final ip = InternetAddress.tryParse(url.host);
  final isLocal =
      url.host == 'localhost' || (ip != null && !isPublicAddress(ip));
  return isLocal && url.path.startsWith(sampleSitePath);
}

/// Returns the HTML of a page of the sample website, or null when [path] is not
/// one.
///
/// The agenda is deliberately not on the first page, so the agent has to look
/// for it like on a real website. The conference always starts
/// tomorrow.
String? samplePage(String path) {
  final now = DateTime.now();
  final conference = sampleConference(
    DateTime(now.year, now.month, now.day + 1),
  );
  return switch (path) {
    sampleSitePath || '$sampleSitePath/' => _home(conference),
    '$sampleSitePath/schedule' => _schedule(conference),
    '$sampleSitePath/venue' => _venue(conference),
    _ => null,
  };
}

String _home(Conference conference) => _page(conference.name, '''
<h1>${_escape(conference.name)}</h1>
<p>Talks and workshops about Flutter, Dart and agents.</p>
<p>Come for the talks and stay for the hallway. See the
<a href="$sampleSitePath/schedule">full programme</a>.</p>''');

String _venue(Conference conference) => _page('Venue', '''
<h1>Venue</h1>
<p>Madrid, Spain. All times are local (${_escape(conference.timeZone ?? '')}).</p>
<p>There is a cloakroom, a quiet room and good coffee.</p>''');

String _schedule(Conference conference) {
  final body = StringBuffer('<h1>Programme</h1>\n');
  if (conference.timeZone case final timeZone?) {
    body.writeln('<p>Time zone: ${_escape(timeZone)}</p>');
  }
  final days = {for (final talk in conference.talks) talk.start.split('T')[0]};
  for (final day in days) {
    body.writeln(
      '''
<h2>$day</h2>
<table>
<tr><th>Time</th><th>Type</th><th>Room</th><th>Session</th><th>Speakers</th></tr>''',
    );
    for (final talk in conference.talks.where((t) => t.start.startsWith(day))) {
      body.writeln(
        '<tr><td>${talk.start.substring(11)} - ${talk.end.substring(11)}</td>'
        '<td>${talk.isBreak ? 'Break' : 'Talk'}</td>'
        '<td>${_escape(talk.room ?? '')}</td>'
        '<td><strong>${_escape(talk.title)}</strong>'
        '<p>${_escape(talk.description ?? '')}</p></td>'
        '<td>${_escape(talk.speakers.join(', '))}</td></tr>',
      );
    }
    body.writeln('</table>');
  }
  return _page('Programme | ${conference.name}', '$body');
}

String _page(String title, String body) =>
    '''
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>${_escape(title)}</title>
<style>
body { font: 16px/1.5 system-ui; max-width: 60rem; margin: 2rem auto; padding: 0 1rem }
nav a { margin-right: 1rem }
td, th { padding: .5rem; text-align: left; vertical-align: top; border-bottom: 1px solid #ddd }
</style>
</head>
<body>
<nav><a href="$sampleSitePath">Home</a><a href="$sampleSitePath/venue">Venue</a><a href="$sampleSitePath/schedule">Programme</a></nav>
<main>
$body
</main>
<footer><p>A fictional conference for the Lanyard example.</p></footer>
</body>
</html>
''';

String _escape(String text) => const HtmlEscape().convert(text);
