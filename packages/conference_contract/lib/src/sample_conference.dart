import 'conference.dart';

/// A fictional two-day conference with clashes to resolve and incomplete data,
/// as real agendas have.
///
/// It starts on [day], so reminders can be tried on a future date.
Conference sampleConference(DateTime day, {String sourceUrl = 'sample'}) {
  final nextDay = DateTime(day.year, day.month, day.day + 1);
  var next = 1;
  Talk slot(
    String start,
    String end,
    String title, {
    String? room,
    List<String> speakers = const [],
    String? description,
    DateTime? on,
  }) => Talk(
    id: 't${next++}',
    title: title,
    speakers: speakers,
    start: '${_isoDate(on ?? day)}T$start',
    end: '${_isoDate(on ?? day)}T$end',
    room: room,
    description: description,
    isBreak: speakers.isEmpty,
  );

  final (main, lab, loft) = ('Main Stage', 'The Lab', 'The Loft');
  return Conference(
    name: 'Widget Days',
    sourceUrl: sourceUrl,
    timeZone: 'Europe/Madrid',
    talks: [
      slot('08:30', '09:00', 'Registration and coffee'),
      slot(
        '09:00',
        '09:40',
        'Keynote: Apps That Act',
        room: main,
        speakers: ['Nora Vidal'],
        description: 'What changes when an app can be driven by a person or by an agent.',
      ),
      slot(
        '09:50',
        '10:30',
        'Your First Full-Stack Agent',
        room: main,
        speakers: ['Teo Marsh'],
        description:
            'Beginner friendly. Build an agent that calls code on the phone.',
      ),
      slot(
        '09:50',
        '10:30',
        'Slivers Without Tears',
        room: lab,
        speakers: ['Ines Calder'],
        description: 'Intermediate. Custom scroll effects, explained from the ground up.',
      ),
      slot(
        '09:50',
        '11:20',
        'Workshop: Testing Widgets for Real',
        room: loft,
        speakers: ['Marek Olsen'],
        description: 'Hands-on, 90 minutes, bring a laptop. All levels.',
      ),
      slot(
        '10:40',
        '11:20',
        'Prompt Injection in Mobile Apps',
        room: main,
        speakers: ['Sana Whitlock'],
        description: 'Advanced. Attacks on tool-using agents and how to limit the damage.',
      ),
      slot(
        '10:40',
        '11:20',
        'Shipping Dart on the Server',
        room: lab,
        speakers: ['Bruno Keita'],
        description: 'Intermediate. Deployments, logs and cold starts.',
      ),
      slot('11:20', '11:50', 'Coffee break'),
      slot(
        '11:50',
        '12:30',
        'Impeller Under the Microscope',
        room: main,
        speakers: ['Lena Forst'],
        description: 'Advanced. How a frame is built, and where it gets slow.',
      ),
      slot(
        '11:50',
        '12:30',
        'Accessibility Is a Feature',
        room: lab,
        speakers: ['Omar Quill'],
        description:
            'All levels. Screen readers, contrast and large text in practice.',
      ),
      slot(
        '12:40',
        '13:20',
        'On-Device Models: When and Why',
        room: main,
        speakers: ['Teo Marsh'],
        description: 'Intermediate. Privacy, latency and battery trade-offs.',
      ),
      slot(
        '12:40',
        '13:20',
        'State Management Therapy',
        room: loft,
        speakers: ['Ines Calder'],
        description: 'Beginner friendly. Choosing less, and choosing once.',
      ),
      slot('13:20', '14:30', 'Lunch'),
      slot(
        '14:30',
        '15:10',
        'Evaluating Agents You Can Trust',
        room: main,
        speakers: ['Sana Whitlock'],
        description: 'Intermediate. Test sets, traces and regressions.',
      ),
      slot(
        '14:30',
        '15:10',
        'Animations That Mean Something',
        room: lab,
        speakers: ['Lena Forst'],
        description: 'All levels. Motion as information, not decoration.',
      ),
      slot(
        '15:20',
        '16:00',
        'From Side Project to Store',
        room: main,
        speakers: ['Bruno Keita'],
        description: 'Beginner friendly. Releases, signing and reviews.',
      ),
      slot(
        '15:20',
        '16:00',
        'Meet the Agent Builders',
        room: loft,
        speakers: ['Nora Vidal'],
        description:
            'Open discussion in a small group. Good for meeting people.',
      ),
      slot('16:00', '17:00', 'Evening drinks'),
      slot('09:00', '09:30', 'Coffee', on: nextDay),
      slot(
        '09:30',
        '10:10',
        'Opening Panel: Who Owns the Interface Now?',
        on: nextDay,
        room: main,
        speakers: ['Nora Vidal', 'Omar Quill', 'Lena Forst'],
        description:
            'Three points of view on apps that people and agents share.',
      ),
      slot(
        '10:20',
        '11:00',
        'Everything We Learned Moving a Nine-Year-Old Banking App to Flutter Without Stopping Releases',
        on: nextDay,
        room: main,
        speakers: ['Priya Lund', 'Marek Olsen'],
        description: 'Intermediate. A migration told through its mistakes.',
      ),
      slot(
        '10:20',
        '11:00',
        'Foldables in Practice',
        on: nextDay,
        room: lab,
        speakers: ['Ines Calder'],
        description: 'All levels. Hinges, postures and layouts that rearrange.',
      ),
      slot(
        '10:20',
        '11:50',
        'Workshop: Your App as a Toolbox',
        on: nextDay,
        room: loft,
        speakers: ['Teo Marsh'],
        description: 'Hands-on. Expose what your app already does to an agent.',
      ),
      slot(
        '11:10',
        '11:50',
        'Offline First, Still',
        on: nextDay,
        room: main,
        speakers: ['Bruno Keita'],
      ),
      slot('11:50', '12:10', 'Break', on: nextDay),
      slot(
        '12:10',
        '12:50',
        'Unconference: Bring Your Own Topic',
        on: nextDay,
        speakers: ['Everyone'],
        description: 'The room is announced on the day.',
      ),
      slot(
        '12:10',
        '12:50',
        'Reading Traces Like a Detective',
        on: nextDay,
        room: lab,
        speakers: ['Sana Whitlock'],
        description: 'Advanced. Find out why an agent did what it did.',
      ),
      slot('13:00', '13:20', 'Closing', on: nextDay),
    ],
  );
}

String _isoDate(DateTime date) => date.toIso8601String().substring(0, 10);
