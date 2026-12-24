import 'package:material_ui/material_ui.dart';

import 'sticker.dart';

/// A large sticker beside the programme.
class Pane extends StatelessWidget {
  const Pane({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 12, 12),
    child: Sticker(radius: 28, child: child),
  );
}
