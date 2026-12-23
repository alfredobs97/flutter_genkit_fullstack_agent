import 'package:material_ui/material_ui.dart';

import 'sticker.dart';
import 'theme.dart';

/// Shared frame. The label says why the agent stopped to show this.
class DeviceCard extends StatelessWidget {
  const DeviceCard({
    super.key,
    required this.icon,
    required this.label,
    required this.children,
    this.color,
  });

  final IconData icon;
  final String label;
  final List<Widget> children;
  final Color? color;

  @override
  Widget build(BuildContext context) => Sticker(
    color: color,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(icon, size: 18),
              Expanded(child: Text(label, style: mono(13))),
            ],
          ),
          ...children,
        ],
      ),
    ),
  );
}

class IconLine extends StatelessWidget {
  const IconLine(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Icon(icon, size: 18),
      Expanded(child: Text(text)),
    ],
  );
}
