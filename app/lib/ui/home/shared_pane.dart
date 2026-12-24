import 'package:material_ui/material_ui.dart';

import '../design/pane.dart';
import '../design/pill_tabs.dart';

/// A talk and the assistant that take turns in one pane.
class SharedPane extends StatelessWidget {
  const SharedPane({
    super.key,
    required this.talk,
    required this.assistant,
    required this.talkInFront,
    required this.needsYou,
    required this.onSwitch,
  });

  /// Null when no talk is selected.
  final Widget? talk;

  /// Builds the assistant with the tabs in its header.
  final Widget Function(Widget tabs) assistant;
  final bool talkInFront;

  /// The agent waits for an answer.
  final bool needsYou;

  /// Called with true for the talk and false for the assistant.
  final ValueChanged<bool> onSwitch;

  @override
  Widget build(BuildContext context) {
    final alert = needsYou && talkInFront;
    final tabs = PillTabs(
      isWide: true,
      tabs: {true: 'Talk', false: alert ? 'Needs you' : 'Assistant'},
      selected: talkInFront,
      onSelected: onSwitch,
    );
    return Pane(
      child: IndexedStack(
        index: talkInFront ? 0 : 1,
        sizing: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: tabs,
              ),
              Expanded(
                child: talk == null
                    ? const Center(child: Text('Select a talk to read it here'))
                    : Align(alignment: Alignment.topCenter, child: talk),
              ),
            ],
          ),
          ExcludeFocus(excluding: talkInFront, child: assistant(tabs)),
        ],
      ),
    );
  }
}
