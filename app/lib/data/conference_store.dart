import 'dart:async';
import 'dart:convert';

import 'package:conference_contract/conference_contract.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminders.dart';
import 'talk_times.dart';

/// Everything this app can do, no matter who asks.
///
/// The buttons in `lib/ui` and the tools in `lib/agent/device_tool_runner.dart`
/// call these same methods. Nothing here calls an agent: the store only keeps
/// the plan that one proposes.
class ConferenceStore extends ChangeNotifier {
  ConferenceStore(
    this._preferences,
    this._reminders, {
    this._now = DateTime.now,
  }) {
    _load();
  }

  static const _key = 'lanyard';

  final SharedPreferences _preferences;
  final Reminders _reminders;
  final DateTime Function() _now;

  Conference? _conference;
  Map<String, Talk> _talks = {};
  List<DateTime> _days = [];
  DayPlan? _plan;
  String _aboutMe = '';
  Set<String> _favorites = {};
  Set<String> _reminded = {};
  List<Commitment> _commitments = [];

  Conference? get conference => _conference;
  DayPlan? get plan => _plan;
  String get aboutMe => _aboutMe;
  Set<String> get favoriteTalkIds => Set.unmodifiable(_favorites);
  Set<String> get remindedTalkIds => Set.unmodifiable(_reminded);

  /// In time order.
  Iterable<Talk> get talks => _talks.values;
  Talk? talk(String id) => _talks[id];
  bool isFavorite(String id) => _favorites.contains(id);

  /// The days of the conference, in order.
  List<DateTime> get days => List.unmodifiable(_days);

  /// Personal events on the days of this conference. Events for another one
  /// stay stored, but are neither shown nor sent to the agent.
  List<Commitment> get commitments {
    return [
      for (final commitment in _commitments)
        if (_days.isEmpty || _days.contains(dayOf(commitment.startsAt)))
          commitment,
    ];
  }

  // Conference and plan

  /// Shows [next]. Returns true when the agenda is a different one, and then
  /// favorites, plan and reminders are gone, because talk ids now mean
  /// something else.
  ///
  /// Throws like [talksOf], and then keeps the current conference.
  bool openConference(Conference next) {
    final sorted = talksOf(next);
    final isNew = !setEquals(_agendaOf(_conference), _agendaOf(next));
    _setConference(next, sorted);
    if (isNew) {
      _plan = null;
      _favorites = {};
      _undoable.clear();
      unawaited(cancelReminders());
    }
    _changed();
    return isNew;
  }

  void _setConference(Conference conference, List<Talk> sorted) {
    _conference = conference;
    _talks = {for (final talk in sorted) talk.id: talk};
    _days = {for (final talk in sorted) dayOf(talk.startsAt)}.toList();
  }

  /// Returns true when there is a new plan to look at.
  bool setPlan(DayPlan? plan) {
    if (jsonEncode(plan) == jsonEncode(_plan)) return false;
    _plan = plan;
    _changed();
    return plan != null;
  }

  /// The talks in time order.
  ///
  /// Throws [FormatException] when there are none or a time makes no sense.
  static List<Talk> talksOf(Conference conference) {
    final talks = conference.talks;
    if (talks.isEmpty) throw const FormatException('It has no talks.');
    for (final talk in talks) {
      if (!talk.startsAt.isBefore(talk.endsAt)) {
        throw FormatException('"${talk.title}" ends before it starts.');
      }
    }
    return talks..sort((a, b) {
      final byTime = a.start.compareTo(b.start);
      return byTime != 0 ? byTime : (a.room ?? '').compareTo(b.room ?? '');
    });
  }

  static Set<Object?> _agendaOf(Conference? conference) => {
    conference?.timeZone,
    for (final talk in conference?.talks ?? <Talk>[])
      (talk.id, talk.title, talk.start, talk.end, talk.room),
  };

  // Favorites

  final _undoable = <FavoriteChange>{};

  /// Stars and unstars talks. Ids of breaks, or of nothing in the agenda, are
  /// reported.
  FavoriteChange updateFavorites({
    Iterable<String> add = const [],
    Iterable<String> remove = const [],
  }) {
    bool isTalk(String id) => _talks[id]?.isBreak == false;
    final after = {..._favorites, ...add.where(isTalk)}..removeAll(remove);
    Map<String, String> titles(Set<String> ids) => {
      for (final id in ids) id: ?_talks[id]?.title,
    };
    final removed = _favorites.difference(after);
    final change = FavoriteChange(
      added: titles(after.difference(_favorites)),
      removed: titles(removed),
      removedReminder: removed.any(_reminded.contains),
      unknown: {
        for (final id in [...add, ...remove])
          if (!isTalk(id)) id,
      },
    );
    if (change.added.isEmpty && change.removed.isEmpty) return change;
    _favorites = after;
    _undoable.add(change);
    for (final id in change.removed.keys.where(_reminded.contains)) {
      unawaited(_quietly(() => _reminders.cancel(_notificationId(id))));
    }
    _reminded = _reminded.difference(change.removed.keys.toSet());
    _changed();
    return change;
  }

  /// False once undone, or when another conference was opened since.
  bool canUndo(FavoriteChange change) => _undoable.contains(change);

  void undoFavorites(FavoriteChange change) {
    if (!_undoable.remove(change)) return;
    updateFavorites(add: change.removed.keys, remove: change.added.keys);
  }

  /// Titles of the favorites and commitments that overlap with [talk].
  List<String> clashesWith(Talk talk) => [
    for (final other in _yourDuring(talk))
      if (other.id != talk.id) other.title,
  ];

  List<({String? id, String title, DateTime start, DateTime end})> _yourDuring(
    Talk talk,
  ) {
    final yours = [
      for (final Talk(:id, :title, :startsAt, :endsAt)
          in _favorites.map(this.talk).nonNulls)
        (id: id, title: title, start: startsAt, end: endsAt),
      for (final Commitment(:title, :startsAt, :endsAt) in commitments)
        (id: null, title: title, start: startsAt, end: endsAt),
    ];
    final (start, end) = (talk.startsAt, talk.endsAt);
    return yours.where((it) => overlaps(start, end, it.start, it.end)).toList();
  }

  // About me and commitments

  void setAboutMe(String text) {
    _aboutMe = text.trim();
    _changed();
  }

  void addCommitment(Commitment commitment) {
    _commitments = [..._commitments, commitment]
      ..sort((a, b) => a.start.compareTo(b.start));
    _changed();
  }

  void removeCommitment(Commitment commitment) {
    _commitments = [..._commitments]..remove(commitment);
    _changed();
  }

  // Reminders

  /// Schedules a notification before each talk. Never throws: whatever could
  /// not be scheduled is explained in `problem`.
  Future<({List<String> scheduled, String? problem})> scheduleReminders(
    Iterable<String> talkIds, {
    required int minutesBefore,
  }) async {
    final (:due, :problems) = _dueReminders(talkIds, minutesBefore);

    // The person can go on using the app while the system schedules.
    final starred = favoriteTalkIds;
    bool isUnchanged(Talk talk) =>
        identical(_talks[talk.id], talk) &&
        (isFavorite(talk.id) || !starred.contains(talk.id));

    final scheduled = <String>[];
    try {
      if (due.isNotEmpty) await _reminders.prepare();
      for (final MapEntry(key: talk, value: at) in due.entries) {
        if (isUnchanged(talk)) {
          final notificationId = _notificationId(talk.id);
          await _reminders.schedule(
            notificationId,
            title: talk.title,
            body: [clockLabel(talk.startsAt), ?talk.room].join(' · '),
            at: at,
          );
          if (isUnchanged(talk)) {
            // At once, so that unstarring it during the next one cancels it.
            _reminded = {..._reminded, talk.id};
            scheduled.add(talk.id);
            continue;
          }
          await _quietly(() => _reminders.cancel(notificationId));
        }
        problems.add('"${talk.title}" changed in the meantime.');
      }
    } on RemindersUnavailable catch (e) {
      problems.add(e.message);
    } catch (e) {
      problems.add('The system refused the notification: $e');
    }
    if (scheduled.isNotEmpty) _changed();
    return (
      scheduled: scheduled.where(_reminded.contains).toList(),
      problem: problems.isEmpty ? null : problems.join(' '),
    );
  }

  /// When to remind of each talk, and why some cannot have a reminder.
  ({Map<Talk, DateTime> due, List<String> problems}) _dueReminders(
    Iterable<String> talkIds,
    int minutesBefore,
  ) {
    final due = <Talk, DateTime>{};
    final problems = <String>[];
    for (final id in talkIds.toSet()) {
      final talk = _talks[id];
      if (talk == null) {
        problems.add('"$id" is not in the agenda.');
        continue;
      }
      final at = toMoment(
        talk.startsAt,
        _conference?.timeZone,
      ).subtract(Duration(minutes: minutesBefore));
      if (at.isAfter(_now())) {
        due[talk] = at;
      } else {
        problems.add('It is too late to remind you of "${talk.title}".');
      }
    }
    return (due: due, problems: problems);
  }

  Future<void> cancelReminders() async {
    _reminded = {};
    _changed();
    await _quietly(_reminders.cancelAll);
  }

  int _notificationId(String talkId) => _talks.keys.toList().indexOf(talkId);

  /// Failing to cancel must not block what the person was really doing.
  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Could not cancel reminders: $e');
    }
  }

  // Storage

  void _changed() {
    notifyListeners();
    unawaited(_save());
  }

  Future<void> _save() async {
    final json = jsonEncode({
      'conference': _conference,
      'plan': _plan,
      'aboutMe': _aboutMe,
      'favorites': _favorites.toList(),
      'reminded': _reminded.toList(),
      'commitments': _commitments,
    });
    try {
      await _preferences.setString(_key, json);
    } catch (e) {
      debugPrint('Could not save: $e');
    }
  }

  void _load() {
    final stored = _preferences.getString(_key);
    if (stored == null) return;
    try {
      final json = jsonDecode(stored) as Map<String, dynamic>;
      List<String> strings(String key) => (json[key] as List).cast<String>();

      // Fields are parsed when they are read. Read them here, where damaged
      // data does no harm, and keep nothing until all of it is good.
      final commitments = [
        for (final item in json['commitments'] as List)
          if (Commitment.fromJson(item as Map<String, dynamic>) case final it)
            Commitment(
              title: it.title,
              start: formatWallClock(it.startsAt),
              end: formatWallClock(it.endsAt),
            ),
      ];
      DayPlan? plan;
      if (json['plan'] case final Map<String, dynamic> saved) {
        final DayPlan(:summary, :talks) = DayPlan.fromJson(saved);
        plan = DayPlan(
          summary: summary,
          talks: [
            for (final talk in talks)
              PlannedTalk(talkId: talk.talkId, reason: talk.reason),
          ],
        );
      }
      final aboutMe = json['aboutMe'] as String;
      final favorites = strings('favorites').toSet();
      final reminded = strings('reminded').toSet();
      if (json['conference'] case final Map<String, dynamic> saved) {
        final conference = Conference.fromJson(saved);
        final sorted = talksOf(conference);
        _agendaOf(conference);
        _setConference(conference, sorted);
      }
      _aboutMe = aboutMe;
      _commitments = commitments;
      _plan = plan;
      _favorites = favorites;
      _reminded = reminded;
    } catch (e) {
      debugPrint('Ignoring saved data that cannot be read: $e');
    }
  }
}

/// What [ConferenceStore.updateFavorites] really changed.
class FavoriteChange {
  const FavoriteChange({
    required this.added,
    required this.removed,
    required this.unknown,
    required this.removedReminder,
  });

  /// Titles by talk id.
  final Map<String, String> added;
  final Map<String, String> removed;

  final Set<String> unknown;

  /// Reminders go away with the star, and undo does not schedule them again.
  final bool removedReminder;
}
