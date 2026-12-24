import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../agent/activity_log.dart';
import '../design/colors.dart';
import '../design/sticker.dart';
import '../design/theme.dart';

/// Shows which agent took each step, and where it ran.
class UnderTheHood extends StatelessWidget {
  const UnderTheHood({super.key, required this.log});
  final ActivityLog log;

  @override
  Widget build(BuildContext context) {
    final entries = log.entries;
    if (entries.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Import a website or send a message. Every step shows up here with '
          'the agent that took it and the place where it ran.',
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, box) => Align(
        alignment: Alignment.topCenter,
        child: ListView.builder(
          reverse: true,
          shrinkWrap: true,
          primary: false,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: entries.length,
          itemBuilder: (_, index) {
            final entry = entries[entries.length - 1 - index];
            return Padding(
              key: ObjectKey(entry),
              // With enough width, every place has its own lane.
              padding: EdgeInsets.only(
                left: box.maxWidth >= 600 ? 72.0 * entry.actor.index : 0,
              ),
              child: _Entry(entry),
            );
          },
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.entry);
  final ActivityEntry entry;

  @override
  Widget build(BuildContext context) {
    final ActivityEntry(:title, :agent, :input, :output) = entry;
    final text = Theme.of(context).textTheme;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _ActorTag(entry.actor),
            Text(agent, style: mono(12)),
            if (input != null && output == null)
              Text('Running', style: text.labelMedium),
          ],
        ),
        Text(title, style: text.labelLarge),
      ],
    );
    if (input == null && output == null) {
      return ListTile(dense: true, title: heading);
    }
    return ExpansionTile(
      dense: true,
      shape: const Border(),
      title: heading,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedAlignment: Alignment.topLeft,
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, value) in [('Input', input), ('Output', output)])
          if (value != null)
            SelectableText('$label  ${_describe(value)}', style: mono(12)),
      ],
    );
  }

  static String _describe(Object value) {
    final text = value is String
        ? value
        : const JsonEncoder.withIndent('  ').convert(value);
    return text.length > 2000 ? '${text.substring(0, 2000)}…' : text;
  }
}

class _ActorTag extends StatelessWidget {
  const _ActorTag(this.actor);
  final Actor actor;

  @override
  Widget build(BuildContext context) => switch (actor) {
    Actor.server => const Tag(
      Icons.cloud_outlined,
      'SERVER',
      color: Pastel.sky,
    ),
    Actor.device => const Tag(Icons.smartphone, 'DEVICE', color: Pastel.mint),
    Actor.you => const Tag(Icons.person_outline, 'YOU', color: Pastel.butter),
  };
}
