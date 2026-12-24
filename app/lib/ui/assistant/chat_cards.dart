import 'package:material_ui/material_ui.dart';

import '../../agent/chat_items.dart';
import '../../data/conference_store.dart';
import '../design/colors.dart';
import '../design/device_card.dart';
import '../design/sticker.dart';
import '../design/theme.dart';
import 'request_cards.dart';

class ChatItemView extends StatelessWidget {
  const ChatItemView({
    super.key,
    required this.item,
    required this.store,
    this.onOpenMyDay,
    this.onShowTalk,
  });

  final ChatItem item;
  final ConferenceStore store;
  final VoidCallback? onOpenMyDay;
  final ValueChanged<String>? onShowTalk;

  @override
  Widget build(BuildContext context) => switch (item) {
    UserMessage(:final text, :final forgotten) => _UserBubble(
      text,
      forgotten: forgotten,
    ),
    AgentMessage(:final text) => _AgentText(text),
    FavoritesUpdate(:final change) => _FavoritesCard(
      change,
      store: store,
      onShowTalk: onShowTalk,
    ),
    PlanReady() => _PlanReadyCard(onPressed: onOpenMyDay),
    final Question question => QuestionCard(question),
    final ReminderApproval approval => ApprovalCard(approval, store: store),
  };
}

class _UserBubble extends StatelessWidget {
  const _UserBubble(this.text, {required this.forgotten});

  final String text;
  final bool forgotten;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 4,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 40),
          child: Sticker(
            color: Pastel.sky,
            depth: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(text, style: lightTheme.textTheme.bodyLarge),
            ),
          ),
        ),
        // Keeps the bubble on the right, also when it is alone.
        const SizedBox(width: double.infinity),
        if (forgotten)
          Text(
            'Not finished. The assistant does not remember this message.',
            style: theme.textTheme.labelMedium,
          ),
      ],
    );
  }
}

class _AgentText extends StatelessWidget {
  const _AgentText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        // Models like **bold**. Odd pieces are between two markers.
        for (final (index, piece) in text.trim().split('**').indexed)
          TextSpan(
            text: piece,
            style: index.isOdd
                ? const TextStyle(fontWeight: FontWeight.w700)
                : null,
          ),
      ],
    ),
    style: Theme.of(context).textTheme.bodyLarge,
  );
}

class _PlanReadyCard extends StatelessWidget {
  const _PlanReadyCard({this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => DeviceCard(
    icon: Icons.checklist,
    label: 'Your plan is in My Day',
    color: Pastel.mint,
    children: [
      if (onPressed != null)
        FilledButton.tonal(
          onPressed: onPressed,
          child: const Text('Open My Day'),
        ),
    ],
  );
}

class _FavoritesCard extends StatelessWidget {
  const _FavoritesCard(this.change, {required this.store, this.onShowTalk});

  final FavoriteChange change;
  final ConferenceStore store;
  final ValueChanged<String>? onShowTalk;

  static String _count(String verb, int talks) =>
      '$verb $talks ${talks == 1 ? 'talk' : 'talks'}';

  @override
  Widget build(BuildContext context) {
    final FavoriteChange(:added, :removed) = change;
    final summary = [
      if (added.isNotEmpty) _count('added', added.length),
      if (removed.isNotEmpty) _count('removed', removed.length),
    ].join(', ');
    final canUndo = store.canUndo(change);
    return Semantics(
      container: true,
      liveRegion: true,
      label: canUndo ? 'Undo available' : null,
      child: DeviceCard(
        icon: Icons.auto_awesome,
        label: 'Assistant $summary',
        children: [
          for (final title in added.values) IconLine(Icons.star, title),
          for (final title in removed.values)
            IconLine(Icons.star_border, title),
          if (change.removedReminder)
            const Text('Reminder removed. Undo does not set it again.'),
          if (canUndo)
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => store.undoFavorites(change),
                  icon: const Icon(Icons.undo),
                  label: const Text('Undo'),
                ),
                if (onShowTalk case final onShowTalk?)
                  TextButton(
                    onPressed: () =>
                        onShowTalk({...added, ...removed}.keys.first),
                    child: const Text('Show in agenda'),
                  ),
              ],
            )
          else
            const Text('Not in effect any more'),
        ],
      ),
    );
  }
}
