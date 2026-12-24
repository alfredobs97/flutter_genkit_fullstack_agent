import 'package:material_ui/material_ui.dart';

import '../../agent/agent_runner.dart';
import '../design/colors.dart';
import '../design/device_card.dart';

class ErrorCard extends StatelessWidget {
  const ErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
    this.hint,
  });

  final String message;
  final VoidCallback onRetry;

  /// What still works.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DeviceCard(
        icon: Icons.error_outline,
        label: 'That did not work',
        color: Pastel.salmon,
        children: [
          SelectableText(message),
          if (hint case final hint?) Text(hint),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

/// What the agent is doing now, as far as the stream tells.
class Working extends StatelessWidget {
  const Working({super.key, required this.runner});
  final AgentRunner<Object?> runner;

  @override
  Widget build(BuildContext context) {
    final call = runner.serverCalls.running;
    return Semantics(
      liveRegion: true,
      child: Row(
        spacing: 8,
        children: [
          SizedBox.square(
            dimension: 32,
            child: MediaQuery.disableAnimationsOf(context)
                ? const Icon(Icons.hourglass_top)
                : const LoadingIndicator(),
          ),
          Expanded(
            child: Text(
              call == null
                  ? 'Thinking on the server'
                  : 'Running ${call.title} on the server',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
