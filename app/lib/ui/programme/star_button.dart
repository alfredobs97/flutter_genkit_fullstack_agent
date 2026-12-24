import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/conference_store.dart';
import '../design/button_edge.dart';
import '../design/colors.dart';

/// The same [ConferenceStore.updateFavorites] that the agent calls.
void toggleStar(ConferenceStore store, Talk talk) => store.isFavorite(talk.id)
    ? store.updateFavorites(remove: [talk.id])
    : store.updateFavorites(add: [talk.id]);

/// Outlined on a normal talk. On a starred one it is a sticker of its own, so
/// colour is not the only sign.
class StarButton extends StatelessWidget {
  const StarButton({super.key, required this.store, required this.talk});

  final ConferenceStore store;
  final Talk talk;

  @override
  Widget build(BuildContext context) {
    final starred = store.isFavorite(talk.id);
    return IconButton(
      tooltip: starred
          ? 'Remove ${talk.title} from favorites'
          : 'Add ${talk.title} to favorites',
      color: ink,
      onPressed: () => toggleStar(store, talk),
      icon: Container(
        width: 30,
        height: 30,
        decoration: starred
            ? const ShapeDecoration(
                color: Pastel.amber,
                shape: ButtonEdge(side: BorderSide(color: ink, width: 2)),
              )
            : null,
        child: Icon(
          starred ? Icons.star : Icons.star_border,
          size: starred ? 18 : 24,
        ),
      ),
    );
  }
}
