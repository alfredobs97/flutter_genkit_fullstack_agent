import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/conference_store.dart';
import '../../data/talk_times.dart';

/// What the person is looking at in the programme.
///
/// The home page owns it, so it survives every change of layout.
class ProgrammeSelection extends ChangeNotifier {
  final search = TextEditingController();
  DateTime? _day;
  String? room;
  bool preferList = false;

  /// The first visible talk. The list and the grid are not equally long, so
  /// a scroll offset would mean something else after a change of layout.
  String? anchorTalkId;

  /// Counts the times that something other than the person scrolled.
  int jumps = 0;

  /// The day on screen. One at a time, in every layout.
  DateTime dayIn(ConferenceStore store) {
    final days = store.days;
    return days.contains(_day) ? _day! : days.first;
  }

  void showDay(DateTime? day) => update(() {
    _day = day;
    anchorTalkId = null;
    jumps++;
  });

  void showTalk(Talk talk) {
    clear();
    _day = dayOf(talk.startsAt);
    anchorTalkId = talk.id;
  }

  void clear() {
    room = null;
    search.clear();
    showDay(null);
  }

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }
}
