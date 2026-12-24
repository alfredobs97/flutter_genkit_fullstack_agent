import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../../data/talk_times.dart';
import '../design/colors.dart';
import '../design/sticker.dart';
import '../design/theme.dart';
import 'room_colors.dart';
import 'star_button.dart';
import 'talk_notes.dart';

/// Everything about one talk. It fills a sheet or a pane.
class TalkDetails extends StatelessWidget {
  const TalkDetails({
    super.key,
    required this.agents,
    required this.talk,
    required this.onClose,
  });

  final Agents agents;
  final Talk talk;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([agents.store, agents.planner]),
    builder: (context, _) {
      final store = agents.store;
      final starred = store.isFavorite(talk.id);
      void toggle() => toggleStar(store, talk);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              primary: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Theme(
                    data: lightTheme,
                    child: Material(
                      color: roomColorsOf(store)(talk.room),
                      child: Builder(builder: _header),
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: _details(context),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: starred
                ? OutlinedButton.icon(
                    onPressed: toggle,
                    icon: const Icon(Icons.star),
                    label: const Text('Remove star'),
                  )
                : FilledButton.icon(
                    onPressed: toggle,
                    icon: const Icon(Icons.star_border),
                    label: const Text('Star this talk'),
                  ),
          ),
        ],
      );
    },
  );

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 14, 12, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                '${dayLabel(talk.startsAt)}\n'
                '${clockLabel(talk.startsAt)}-${clockLabel(talk.endsAt)}'
                '${talk.room == null ? '' : ', ${talk.room}'}',
                style: mono(14),
              ),
            ),
            RoundButton(
              tooltip: 'Close talk',
              icon: Icons.close,
              onPressed: onClose,
            ),
          ],
        ),
        Text(talk.title, style: Theme.of(context).textTheme.titleLarge),
      ],
    ),
  );

  Widget _details(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          ...talkNotes(
            agents.store,
            talk,
            agentTag: agentTags(agents)[talk.id],
          ),
          for (final speaker in talk.speakers)
            Row(
              spacing: 12,
              children: [
                ExcludeSemantics(
                  child: Sticker(
                    color: Pastel.butter,
                    radius: 12,
                    depth: 2,
                    child: SizedBox.square(
                      dimension: 40,
                      child: Center(
                        child: Text(
                          _initials(speaker),
                          textScaler: TextScaler.noScaling,
                          style: lightTheme.textTheme.labelLarge,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: Text(speaker, style: text.titleMedium)),
              ],
            ),
          Text(
            talk.description ?? 'The website gives no description.',
            style: text.bodyLarge,
          ),
        ],
      ),
    );
  }

  static String _initials(String name) => name
      .split(' ')
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word.characters.first)
      .join();
}
