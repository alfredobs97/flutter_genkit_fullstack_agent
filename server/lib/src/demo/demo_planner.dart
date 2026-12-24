import 'package:conference_contract/conference_contract.dart';

import '../planner/plan_checker.dart';
import 'demo_model.dart';

const _help =
    'I only understand a few things here:\n'
    '- "Plan my day", with what you like and when you must leave\n'
    '- "Which talks are about testing?"\n'
    '- "Remove" and part of a title\n'
    '- "Remind me 15 minutes before"\n'
    '- "Show me a rejected plan"';

/// Chooses a script from a few words, where a real model understands anything.
DemoStep plannerStep(DemoTurn turn) {
  bool mentions(String words) =>
      RegExp('\\b($words)\\b', caseSensitive: false).hasMatch(turn.text);

  final script = switch (null) {
    _ when mentions('remove|drop|unstar') => _remove,
    _ when mentions('remind|reminder|reminders') => _remind,
    _ when mentions('which talks|what talks|talks about') => _suggest,
    _ when mentions('plan|my day|leave|new to|into|interested') => _plan,
    _ => null,
  };
  if (script == null) return say(_help);

  final agenda = turn.outputsOf('getAgenda').firstOrNull;
  if (agenda == null) {
    return call('Let me look at the agenda and at your day.', [
      ('getAgenda', {}),
      (DeviceTools.readMyDay, {}),
    ]);
  }
  if (agenda['conference'] == null) {
    return say('There is no conference yet. Use Import first.');
  }
  return script(
    turn,
    PlannerState.fromJson(agenda),
    ReadMyDayOutput.fromJson(turn.outputsOf(DeviceTools.readMyDay).first),
  );
}

const _dayQuestion = 'Which day shall I plan?';
const _clashQuestion = 'These two overlap. Which one do you prefer?';

DemoStep _plan(DemoTurn turn, PlannerState state, ReadMyDayOutput me) {
  final conference = state.conference!;
  final days = {for (final t in conference.talks) dayOf(t.start)}.toList()
    ..sort();
  var day = days.length == 1 ? days.single : findDay(turn.text, days);
  if (day == null) {
    final answer = turn.answerTo(_dayQuestion);
    if (answer == null) {
      return _ask('The conference has ${days.length} days.', _dayQuestion, [
        for (final day in days.take(4)) dayLabel(days, day),
      ]);
    }
    day = findDay(answer.text, days) ?? days.first;
  }

  final leaveAt = _leaveTime(turn.text);
  final commitments = [
    ...me.commitments,
    if (leaveAt != null)
      Commitment(title: 'Leave', start: '${day}T$leaveAt', end: '${day}T23:59'),
  ];
  bool fits(List<Talk> talks) => findPlanProblems(conference, [
    for (final talk in talks) PlannedTalk(talkId: talk.id, reason: ''),
  ], commitments: commitments).isEmpty;

  final preference = turn.answerTo(_clashQuestion);
  final interests = _keywords(
    '${me.aboutMe} ${turn.text} ${preference?.text ?? ''}',
  );
  int score(Talk talk) =>
      _matches(talk, interests).length +
      (me.favoriteTalkIds.contains(talk.id) ? 100 : 0) +
      (talk.title == preference?.text ? 1000 : 0);

  final candidates =
      [
        for (final talk in conference.talks)
          if (!talk.isBreak && dayOf(talk.start) == day && fits([talk])) talk,
      ]..sort((a, b) {
        final byScore = score(b).compareTo(score(a));
        return byScore != 0 ? byScore : a.start.compareTo(b.start);
      });
  if (candidates.isEmpty) {
    return say('No talk fits around your commitments on $day.');
  }
  final chosen = <Talk>[];
  for (final talk in candidates) {
    if (fits([...chosen, talk])) chosen.add(talk);
  }

  // The first pair that overlaps and is equally good.
  final clash = [
    for (final talk in chosen)
      for (final rival in candidates)
        if (rival != talk &&
            score(rival) == score(talk) &&
            !fits([talk, rival]))
          [talk, rival],
  ].firstOrNull;
  final showsRejection = turn.text.toLowerCase().contains('rejected');
  if (clash != null && preference == null && !showsRejection) {
    return _ask('Both fit you equally well.', _clashQuestion, [
      for (final talk in clash) talk.title,
    ]);
  }

  chosen.sort((a, b) => a.start.compareTo(b.start));
  DemoStep propose(String text, List<Talk> talks) => call(text, [
    (
      'proposePlan',
      {
        'summary': 'Chosen by the demo script for $day.',
        'talks': [
          for (final talk in talks)
            {
              'talkId': talk.id,
              'reason': talk.title == preference?.text
                  ? 'You preferred it to another one.'
                  : _reason(talk, me, interests),
            },
        ],
        'commitments': [for (final c in commitments) c.toJson()],
      },
    ),
  ]);
  final proposals = turn.outputsOf('proposePlan');
  if (proposals.isEmpty) {
    return showsRejection && clash != null
        ? propose('I propose two talks that overlap, on purpose.', clash)
        : propose('Checking the plan.', chosen);
  }
  if (proposals.last['accepted'] != true) {
    final problems = problemsIn(proposals.last);
    return proposals.length == 1
        ? propose('The server refused it: $problems I will fix it.', chosen)
        : say('I could not make a valid plan. $problems');
  }

  final reminders = turn.outputsOf(DeviceTools.scheduleReminders).firstOrNull;
  if (reminders == null) {
    // Two device tools in one response: the app answers both at once.
    return call('The plan is valid. I star the talks and prepare reminders.', [
      (
        DeviceTools.updateFavorites,
        {
          'add': [
            for (final talk in chosen)
              if (!me.favoriteTalkIds.contains(talk.id)) talk.id,
          ],
          'remove': <String>[],
        },
      ),
      (
        DeviceTools.scheduleReminders,
        {
          'talkIds': [for (final talk in chosen) talk.id],
          'minutesBefore': 10,
        },
      ),
    ]);
  }
  return say(
    [
      'Your plan has ${chosen.length} talks.',
      if (commitments.isNotEmpty) 'It respects your commitments.',
      if (preference != null && preference.text == null)
        'You skipped my question, so I chose for you.',
      _remindersSummary(reminders),
    ].join(' '),
  );
}

const _removeQuestion = 'Which one shall I remove?';

DemoStep _remove(DemoTurn turn, PlannerState state, ReadMyDayOutput me) {
  final planned = state.plan?.talks ?? const <PlannedTalk>[];
  final words = _words(turn.text).where((word) => word.length > 2);
  final matches = [
    for (final talk in state.conference!.talks)
      if (me.favoriteTalkIds.contains(talk.id) ||
          planned.any((p) => p.talkId == talk.id))
        if (words.isNotEmpty && words.every(talk.title.toLowerCase().contains))
          talk,
  ];
  if (matches.isEmpty) {
    return say('I did not find that talk in your plan or favourites.');
  }
  var talk = matches.first;
  if (matches.length > 1) {
    final answer = turn.answerTo(_removeQuestion);
    if (answer == null) {
      return _ask('Several talks match.', _removeQuestion, [
        for (final talk in matches.take(4)) talk.title,
      ]);
    }
    final choice = matches.where((t) => t.title == answer.text).firstOrNull;
    if (choice == null) return say('Fine, I left everything as it was.');
    talk = choice;
  }

  final rest = [
    for (final p in planned)
      if (p.talkId != talk.id) p.toJson(),
  ];
  final wasPlanned = rest.length < planned.length;
  final proposal = turn.outputsOf('proposePlan').firstOrNull;
  if (wasPlanned && rest.isNotEmpty && proposal == null) {
    return call('Updating the plan.', [
      (
        'proposePlan',
        {
          'summary': 'The plan without "${talk.title}".',
          'talks': rest,
          'commitments': [for (final c in me.commitments) c.toJson()],
        },
      ),
    ]);
  }
  if (me.favoriteTalkIds.contains(talk.id) &&
      turn.outputsOf(DeviceTools.updateFavorites).isEmpty) {
    return call('Removing the star.', [
      (
        DeviceTools.updateFavorites,
        {
          'add': <String>[],
          'remove': [talk.id],
        },
      ),
    ]);
  }
  return say(switch (proposal) {
    {'accepted': true} => 'I removed "${talk.title}".',
    null when !wasPlanned => 'I removed "${talk.title}" from favourites.',
    null => 'It was the only talk of the plan, so the plan stays as it was.',
    _ => 'The plan stays as it was. ${problemsIn(proposal)}',
  });
}

DemoStep _remind(DemoTurn turn, PlannerState state, ReadMyDayOutput me) {
  final result = turn.outputsOf(DeviceTools.scheduleReminders).firstOrNull;
  if (result != null) return say(_remindersSummary(result));

  final ids = state.plan == null
      ? me.favoriteTalkIds
      : [for (final talk in state.plan!.talks) talk.talkId];
  if (ids.isEmpty) return say('Star some talks or ask me for a plan first.');
  final minutes = RegExp(r'(\d{1,3}) ?min').firstMatch(turn.text)?[1];
  return call('Preparing the reminders.', [
    (
      DeviceTools.scheduleReminders,
      {
        'talkIds': ids,
        'minutesBefore': int.parse(minutes ?? '10').clamp(0, 60),
      },
    ),
  ]);
}

DemoStep _suggest(DemoTurn turn, PlannerState state, ReadMyDayOutput me) {
  final interests = _keywords(turn.text);
  final talks = [
    for (final talk in state.conference!.talks)
      if (!talk.isBreak && _matches(talk, interests).isNotEmpty)
        '"${talk.title}"',
  ];
  return say(
    talks.isEmpty
        ? 'No title or description contains those words.'
        : 'These mention it: ${talks.take(4).join(', ')}.',
  );
}

DemoStep _ask(String text, String question, List<String> options) =>
    call(text, [
      (DeviceTools.askUser, {'question': question, 'options': options}),
    ]);

String _remindersSummary(Map<String, dynamic> json) {
  final result = ScheduleRemindersOutput.fromJson(json);
  if (!result.approved) return 'No reminders, as you prefer.';
  return [
    'Reminders set: ${result.scheduledTalkIds.length}.',
    ?result.problem,
  ].join(' ');
}

String _reason(Talk talk, ReadMyDayOutput me, Set<String> interests) {
  if (me.favoriteTalkIds.contains(talk.id)) return 'You had starred it.';
  final match = _matches(talk, interests).firstOrNull;
  return match == null
      ? 'It fits in a free slot.'
      : 'It mentions "$match", close to what you told me.';
}

String? _leaveTime(String text) {
  final match = RegExp(
    r'\bleave\b\D*(\d{1,2})[:.](\d\d)',
    caseSensitive: false,
  ).firstMatch(text);
  return match == null ? null : '${match[1]!.padLeft(2, '0')}:${match[2]}';
}

Iterable<String> _matches(Talk talk, Set<String> interests) {
  final text = '${talk.title} ${talk.description ?? ''}'.toLowerCase();
  return interests.where((word) => RegExp('\\b$word').hasMatch(text));
}

/// A tiny stand-in for understanding what the person likes.
const _related = {
  'ai': ['agent', 'model'],
  'new': ['beginner'],
  'people': ['discussion', 'meeting'],
};

Set<String> _keywords(String text) => {
  for (final word in _words(text)) ...[
    if (word.length > 3) word,
    ...?_related[word],
  ],
};

const _commonWords = {
  'about', 'and', 'around', 'before', 'day', 'days', 'drop', 'flutter', //
  'for', 'from', 'good', 'into', 'know', 'leave', 'like', 'love', 'must',
  'plan', 'please', 'rejected', 'remove', 'show', 'talk', 'talks', 'that',
  'the', 'unstar', 'very', 'want', 'what', 'which', 'with', 'you',
};

List<String> _words(String text) => [
  for (final match in RegExp(
    r"[\p{L}']+",
    unicode: true,
  ).allMatches(text.toLowerCase()))
    if (match[0]!.length > 1 && !_commonWords.contains(match[0])) match[0]!,
];
