import 'package:material_ui/material_ui.dart';

import '../../agent/agents.dart';
import '../assistant/under_the_hood.dart';
import '../design/layout.dart';
import '../design/pane.dart';
import '../design/sticker.dart';
import '../import/import_panel.dart';
import 'about_me_dialog.dart';

/// First run: an empty badge waiting for a conference.
class Welcome extends StatefulWidget {
  const Welcome({super.key, required this.agents});

  final Agents agents;

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final _importKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final form = ImportPanel(key: _importKey, agents: widget.agents);
    return Stack(
      children: [
        switch (layoutOf(context)) {
          WindowLayout.book || WindowLayout.tabletop => FoldSplit(
            fold: foldOf(context)!,
            first: const _Scrolling(child: _Pitch()),
            second: _Scrolling(child: _Badge(children: [form])),
          ),
          WindowLayout.short => SafeArea(
            child: Row(
              children: [
                const Expanded(child: _Scrolling(child: _Pitch())),
                Expanded(
                  child: _Scrolling(child: _Badge(children: [form])),
                ),
              ],
            ),
          ),
          WindowLayout.compact ||
          WindowLayout.medium => SafeArea(child: _wholeBadge(form)),
          _ => SafeArea(child: _besideLog(_wholeBadge(form))),
        },
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
              child: RoundButton(
                tooltip: 'About me',
                icon: Icons.badge_outlined,
                onPressed: () => showAboutMe(context, widget.agents.store),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _wholeBadge(Widget form) => _Scrolling(
    child: _Badge(children: [const _Pitch(), const SizedBox(height: 24), form]),
  );

  /// Shows the steps of the importer while it works.
  Widget _besideLog(Widget badge) => ListenableBuilder(
    listenable: widget.agents.importer,
    builder: (context, _) => Row(
      children: [
        Expanded(child: badge),
        if (widget.agents.log.entries.isNotEmpty)
          SizedBox(
            width: 400,
            child: Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Pane(child: UnderTheHood(log: widget.agents.log)),
            ),
          ),
      ],
    ),
  );
}

class _Scrolling extends StatelessWidget {
  const _Scrolling({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(16, 64, 22, 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    ),
  );
}

class _Pitch extends StatelessWidget {
  const _Pitch();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          'Which conference are you going to?',
          style: theme.textTheme.headlineMedium,
        ),
        Text(
          'Paste its website. One agent reads the agenda. Then you plan the '
          'day by hand, or with a second agent.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Badged(
    child: Sticker(
      radius: 28,
      depth: 6,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
