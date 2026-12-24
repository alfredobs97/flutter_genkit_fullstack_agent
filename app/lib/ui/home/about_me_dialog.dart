import 'package:material_ui/material_ui.dart';

import '../../data/conference_store.dart';

Future<void> showAboutMe(BuildContext context, ConferenceStore store) async {
  final text = await showDialog<String>(
    context: context,
    builder: (_) => _AboutMeDialog(initial: store.aboutMe),
  );
  if (text != null) store.setAboutMe(text);
}

class _AboutMeDialog extends StatefulWidget {
  const _AboutMeDialog({required this.initial});
  final String initial;

  @override
  State<_AboutMeDialog> createState() => _AboutMeDialogState();
}

class _AboutMeDialogState extends State<_AboutMeDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('About me'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _text,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Interests and level',
            hintText: 'New to Flutter, curious about AI, here to meet people',
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Saved on this device. The agent only sees it when it asks for '
          'your day.',
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _text.text),
        child: const Text('Save'),
      ),
    ],
  );
}
