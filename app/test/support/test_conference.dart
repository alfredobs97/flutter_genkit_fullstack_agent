import 'package:conference_contract/conference_contract.dart';

/// A day with three rooms and real clashes. The ids are `t1`, `t2`, and so on.
///
/// Not the sample of the contract, which can change without breaking tests.
Conference testConference(DateTime day) {
  final date = day.toIso8601String().substring(0, 10);
  const main = 'Main Stage', lab = 'The Lab', loft = 'The Loft';
  const slots = [
    ('08:30', '09:00', 'Registration and coffee', null, null),
    ('09:00', '09:40', 'Keynote: Apps That Act', main, 'Nora Vidal'),
    ('09:50', '10:30', 'Your First Full-Stack Agent', main, 'Teo Marsh'),
    ('09:50', '10:30', 'Slivers Without Tears', lab, 'Ines Calder'),
    (
      '09:50',
      '11:20',
      'Workshop: Testing Widgets for Real',
      loft,
      'Marek Olsen',
    ),
    (
      '10:40',
      '11:20',
      'Prompt Injection in Mobile Apps',
      main,
      'Sana Whitlock',
    ),
    ('10:40', '11:20', 'Shipping Dart on the Server', lab, 'Bruno Keita'),
    ('11:20', '11:50', 'Coffee break', null, null),
    ('11:50', '12:30', 'Impeller Under the Microscope', main, 'Lena Forst'),
    ('11:50', '12:30', 'Accessibility Is a Feature', lab, 'Omar Quill'),
    ('12:40', '13:20', 'On-Device Models: When and Why', main, 'Teo Marsh'),
    ('12:40', '13:20', 'State Management Therapy', loft, 'Ines Calder'),
    ('13:20', '14:30', 'Lunch', null, null),
    (
      '14:30',
      '15:10',
      'Evaluating Agents You Can Trust',
      main,
      'Sana Whitlock',
    ),
    ('14:30', '15:10', 'Animations That Mean Something', lab, 'Lena Forst'),
    ('15:20', '16:00', 'From Side Project to Store', main, 'Bruno Keita'),
    ('15:20', '16:00', 'Meet the Agent Builders', loft, 'Nora Vidal'),
    ('16:00', '17:00', 'Closing and networking', null, null),
  ];
  return Conference(
    name: 'Widget Days',
    sourceUrl: 'https://example.com',
    timeZone: 'Europe/Madrid',
    talks: [
      for (final (index, (start, end, title, room, speaker)) in slots.indexed)
        Talk(
          id: 't${index + 1}',
          title: title,
          speakers: [?speaker],
          start: '${date}T$start',
          end: '${date}T$end',
          room: room,
          description: speaker == null ? null : 'What $speaker says about it.',
          isBreak: speaker == null,
        ),
    ],
  );
}

/// Copies [conference] with other rooms.
Conference withRooms(
  Conference conference,
  String? Function(Talk talk) roomOf,
) {
  return Conference(
    name: conference.name,
    sourceUrl: conference.sourceUrl,
    talks: [
      for (final talk in conference.talks)
        Talk(
          id: talk.id,
          title: talk.title,
          speakers: talk.speakers,
          start: talk.start,
          end: talk.end,
          room: roomOf(talk),
          isBreak: talk.isBreak,
        ),
    ],
  );
}

/// What real websites do to a layout: two days, no room, many speakers, long
/// names and a talk of [shortest] minutes.
Conference hardConference({int shortest = 10}) {
  Talk talk(
    int id,
    String start,
    String end, {
    String? room = 'Auditorium Adalberto de la Fuente',
    String title = 'Short',
  }) => Talk(
    id: 'h$id',
    title: title,
    speakers: ['Maximiliana Featherstonehaugh', 'Bo Li', 'Ana Ruiz', 'Joe Doe'],
    start: start,
    end: end,
    room: room,
    isBreak: false,
  );
  return Conference(
    name: 'International Conference of Widgets and Agents 2027',
    sourceUrl: 'https://example.com',
    talks: [
      talk(
        1,
        '2027-03-01T09:00',
        '2027-03-01T09:40',
        title:
            'A very long title that explains everything the talk is going to '
            'say, including the conclusions and the name of the framework',
      ),
      talk(2, '2027-03-01T09:00', '2027-03-01T09:40', room: null),
      talk(
        3,
        '2027-03-01T09:${50 - shortest}',
        '2027-03-01T09:50',
        room: 'B',
        title: 'Bolt',
      ),
      talk(4, '2027-03-02T09:00', '2027-03-02T09:40', title: 'Second day'),
    ],
  );
}
