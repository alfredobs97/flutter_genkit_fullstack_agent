import 'package:conference_contract/conference_contract.dart';

/// Two small days with a clash, a talk without room and one with two speakers.
Conference testConference() {
  var next = 1;
  Talk talk(
    String start,
    String end,
    String title, {
    String day = '20',
    String? room = 'Main',
    List<String> speakers = const ['Ada'],
    String? description,
    bool isBreak = false,
  }) => Talk(
    id: 't${next++}',
    title: title,
    speakers: speakers,
    start: '2026-05-${day}T$start',
    end: '2026-05-${day}T$end',
    room: room,
    description: description,
    isBreak: isBreak,
  );

  return Conference(
    name: 'Test Conf',
    sourceUrl: 'https://conf.example/',
    timeZone: 'Europe/Madrid',
    talks: [
      talk('09:00', '09:40', 'Opening keynote', speakers: ['Ada', 'Grace']),
      talk('10:00', '10:40', 'Agents on the phone'),
      talk('10:00', '10:40', 'Agents on the server', room: 'Lab'),
      talk('10:20', '11:20', 'Workshop: widgets', room: null),
      talk('11:20', '11:40', 'Coffee', speakers: [], isBreak: true),
      talk('15:00', '16:00', 'Late talk'),
      talk('09:00', '09:40', 'Closing keynote', day: '21'),
    ],
  );
}

/// [testConference] with its first day only.
Conference oneDayConference() {
  final conference = testConference();
  return conference
    ..talks = [
      for (final talk in conference.talks)
        if (talk.start.startsWith('2026-05-20')) talk,
    ];
}
