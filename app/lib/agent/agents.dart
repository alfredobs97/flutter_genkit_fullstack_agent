import 'package:conference_contract/conference_contract.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/conference_store.dart';
import 'activity_log.dart';
import 'agent_runner.dart';
import 'chat_items.dart';
import 'device_tool_runner.dart';

/// The two agents of this app and the hand-over between them.
///
/// The importer reads websites that nobody controls, so it gets nothing
/// personal. The planner knows the person, so it never reads websites. The
/// only thing that passes from one to the other is a [Conference].
class Agents {
  Agents(this.store, {required this.serverUrl, http.Client? client})
    : _client = client ?? http.Client();

  final ConferenceStore store;
  final String serverUrl;
  final http.Client _client;
  final log = ActivityLog();

  /// A finished import that waits for a yes. Until then nothing is stored.
  final review = ValueNotifier<Conference?>(null);

  late final importer = AgentRunner<ImporterState>(
    name: 'importer',
    serverUrl: serverUrl,
    path: importerAgentPath,
    stateType: ImporterState.$schema,
    readState: () => ImporterState().toJson(),
    store: store,
    deviceTools: const {DeviceTools.askUser},
    log: log,
    client: _client,
    onFinished: (state) {
      final conference = state?.conference;
      if (conference == null) return;
      ConferenceStore.talksOf(conference); // Throws when it is unusable.
      review.value = conference;
    },
  );

  late final AgentRunner<PlannerState> planner = AgentRunner<PlannerState>(
    name: 'planner',
    serverUrl: serverUrl,
    path: plannerAgentPath,
    stateType: PlannerState.$schema,
    readState: () =>
        PlannerState(conference: store.conference, plan: store.plan).toJson(),
    store: store,
    deviceTools: DeviceToolRunner.all,
    log: log,
    client: _client,
    onState: (state) {
      if (store.setPlan(state.plan)) planner.show(PlanReady());
    },
  );

  Future<void> importFrom(String url) {
    cancelImport();
    return importer.send('Import the agenda from $url');
  }

  void cancelImport() {
    review.value = null;
    importer.startOver();
  }

  /// The hand-over, once the person accepts. The importer is done, and what was
  /// said about the old agenda is worth nothing now.
  void openConference(Conference conference) {
    cancelImport();
    store.openConference(conference);
    planner.startOver();
  }

  void dispose() {
    importer.dispose();
    planner.dispose();
    review.dispose();
    _client.close();
  }
}
