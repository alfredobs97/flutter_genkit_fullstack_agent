import 'dart:io';

import 'package:conference_contract/conference_contract.dart';
import 'package:genkit/experimental_io.dart';
import 'package:genkit/genkit.dart';
import 'package:genkit/io.dart';
import 'package:logging/logging.dart';

import 'device_tools.dart';
import 'importer/importer_agent.dart';
import 'planner/planner_agent.dart';
import 'sample_site.dart';
import 'web/page_fetcher.dart';

final _log = Logger('conference_server');

/// Lets Flutter web, which runs on another origin, call the agents.
const _cors = CorsOptions(
  allowedHeaders: [
    'Content-Type',
    'Accept',
    'Authorization',
    'X-Genkit-Stream-Id',
  ],
);

/// Serves both agents and the sample conference website.
///
/// Pass [port] 0 to let the system choose a free one.
Future<HttpServer> serveConference(
  Genkit ai, {
  required ModelRef model,
  int port = 8080,
  InternetAddress? host,
}) async {
  final server = await HttpServer.bind(host ?? InternetAddress.anyIPv4, port);
  final askUser = defineAskUser(ai);
  final importer = defineImporterAgent(
    ai,
    model: model,
    fetcher: PageFetcher(samplePort: server.port),
    askUser: askUser,
  );
  final planner = definePlannerAgent(ai, model: model, askUser: askUser);
  final router = GenkitRouter()
    ..addAgent(importer, path: importerAgentPath)
    ..addAgent(planner, path: plannerAgentPath);

  server.listen((request) async {
    try {
      if (request.method == 'OPTIONS') {
        // Genkit 1.0.3 sends its empty CORS answer chunked, which browsers
        // reject.
        request.response.contentLength = 0;
      }
      if (await router.handleHttpRequest(request, cors: _cors)) return;
      final page = request.method == 'GET'
          ? samplePage(request.uri.path)
          : null;
      request.response
        ..statusCode = page == null ? HttpStatus.notFound : HttpStatus.ok
        ..headers.contentType = page == null
            ? ContentType.text
            : ContentType.html
        ..write(page ?? 'Not found');
      await request.response.close();
    } catch (error, stackTrace) {
      // Usually the client went away in the middle of a response.
      _log.warning('Failed to serve ${request.uri.path}', error, stackTrace);
    }
  });
  return server;
}
