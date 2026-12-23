import 'dart:convert';

import 'package:genkit/client.dart';

/// Where a step ran: on the server, on this device, or in the person's head.
enum Actor { server, device, you }

class ActivityEntry {
  ActivityEntry(this.agent, this.actor, this.title, {this.input, this.output});

  /// `importer` or `planner`.
  final String agent;
  final Actor actor;
  final String title;
  final Object? input;
  Object? output;
}

/// The "Under the hood" view, shared by both agents. It only observes; nothing
/// depends on it.
class ActivityLog {
  final entries = <ActivityEntry>[];
}

/// Picks the server tools of one run out of its messages.
class ServerCalls {
  ServerCalls(this._log, this._agent);

  final ActivityLog _log;
  final String _agent;
  final _byRef = <String, ActivityEntry>{};

  Iterable<ActivityEntry> get all => _byRef.values;

  /// The tool that is running now, if any.
  ActivityEntry? get running {
    final last = all.lastOrNull;
    return last?.output == null ? last : null;
  }

  /// Parts are seen twice, in the stream and in the final response, because
  /// the stream alone does not carry every result.
  void observe(Iterable<Part> parts, {required Set<String> deviceTools}) {
    for (final part in parts) {
      if (part.toolRequestPart case ToolRequestPart(
        :final toolRequest,
        :final metadata,
      )) {
        if (deviceTools.contains(toolRequest.name)) continue;
        if (metadata?['interrupt'] != null) continue;
        final entry = _entry(
          toolRequest.name,
          toolRequest.ref ?? jsonEncode(toolRequest.input),
          input: toolRequest.input,
        );
        entry.output ??= metadata?['pendingOutput'];
      }
      if (part.toolResponsePart?.toolResponse case final response?) {
        if (deviceTools.contains(response.name)) continue;
        final entry = response.ref == null
            ? all.where((e) => e.title == response.name).lastOrNull
            : _entry(response.name, response.ref!);
        entry?.output ??= response.output;
      }
    }
  }

  ActivityEntry _entry(String name, String ref, {Object? input}) =>
      _byRef.putIfAbsent('$name $ref', () {
        final entry = ActivityEntry(_agent, Actor.server, name, input: input);
        _log.entries.add(entry);
        return entry;
      });
}
