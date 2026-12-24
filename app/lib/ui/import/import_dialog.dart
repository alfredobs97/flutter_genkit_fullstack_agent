import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../design/layout.dart';
import 'import_panel.dart';

/// Replaces the open conference. Closing it stops the import.
Future<void> showImportDialog(BuildContext context, Agents agents) async {
  agents.cancelImport();
  final panel = GlobalKey();
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    // On a phone, the page also fills the place behind the status bar.
    useSafeArea: false,
    // On a foldable, next to the fold: on the right or on the lower half.
    anchorPoint: const Offset(double.maxFinite, double.maxFinite),
    builder: (context) {
      void close() => Navigator.pop(context);
      final content = ImportPanel(key: panel, agents: agents, onOpened: close);
      const title = Text('Open another conference');
      final closeButton = TextButton(
        onPressed: close,
        child: const Text('Close'),
      );
      if (layoutOf(context) != WindowLayout.compact) {
        return SafeArea(
          child: AlertDialog(
            scrollable: true,
            title: title,
            content: SizedBox(width: 480, child: content),
            actions: [closeButton],
          ),
        );
      }
      return Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const FittedBox(fit: BoxFit.scaleDown, child: title),
            actions: [closeButton, const SizedBox(width: 8)],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SafeArea(top: false, child: content),
          ),
        ),
      );
    },
  );
  agents.cancelImport();
}
