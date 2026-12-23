import 'dart:async';

import 'package:conference_contract/conference_contract.dart';

import '../data/conference_store.dart';

/// Something in the conversation, in the order it happened.
sealed class ChatItem {}

class UserMessage extends ChatItem {
  UserMessage(this.text);
  final String text;

  /// Its turn failed or was stopped, so it is not in the history that the
  /// agent gets.
  bool forgotten = false;
}

class AgentMessage extends ChatItem {
  String text = '';
}

/// The agent changed the favorites. It did not ask, so we offer undo.
class FavoritesUpdate extends ChatItem {
  FavoritesUpdate(this.change);
  final FavoriteChange change;
}

/// The agent left a new plan in My Day.
class PlanReady extends ChatItem {}

/// A device tool that waits for the person.
sealed class PersonRequest<T> extends ChatItem {
  final _answer = Completer<T>();
  Future<T> get answered => _answer.future;

  T? answer;
  bool cancelled = false;
  bool get isOpen => !_answer.isCompleted;

  /// Only the first answer counts, so double taps are harmless.
  void reply(T value) {
    if (!isOpen) return;
    answer = value;
    _answer.complete(value);
  }

  void cancel() {
    if (!isOpen) return;
    cancelled = true;
    _answer.completeError(const RunCancelled());
  }
}

/// ASK. A null answer means skipped.
class Question extends PersonRequest<String?> {
  Question(this.input);
  final AskUserInput input;
}

/// APPROVE.
class ReminderApproval extends PersonRequest<bool> {
  ReminderApproval(this.input);
  final ScheduleRemindersInput input;

  /// How it went after the approval.
  ScheduleRemindersOutput? result;
}

/// The person stopped the agent, or the app is closing.
class RunCancelled implements Exception {
  const RunCancelled();
}
