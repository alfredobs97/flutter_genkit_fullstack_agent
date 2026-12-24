import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../../agent/chat_items.dart';
import '../../data/conference_store.dart';
import '../design/colors.dart';
import '../design/sticker.dart';

/// Talks that the agent starred or unstarred, by id, while that can be undone.
Map<String, String> agentTags(Agents agents) {
  final store = agents.store;
  return {
    for (final update in agents.planner.items.whereType<FavoritesUpdate>())
      if (store.canUndo(update.change)) ...{
        for (final id in update.change.added.keys)
          if (store.isFavorite(id)) id: 'Added by assistant',
        for (final id in update.change.removed.keys)
          if (!store.isFavorite(id)) id: 'Removed by assistant',
      },
  };
}

/// What the person should know about a talk before anything else.
List<Widget> talkNotes(
  ConferenceStore store,
  Talk talk, {
  required String? agentTag,
}) => [
  if (store.isFavorite(talk.id))
    if (store.clashesWith(talk) case final clashes when clashes.isNotEmpty)
      Tag(
        Icons.call_split,
        'Clashes with ${clashes.join(' and ')}',
        color: Pastel.salmon,
      ),
  if (agentTag != null) Tag(Icons.auto_awesome, agentTag),
  if (store.remindedTalkIds.contains(talk.id))
    const Tag(Icons.notifications_active, 'Reminder set'),
];
