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

/// The whole conversation travels with every request. This leaves room for a long
/// one, and stops a request that would fill the memory.
const _maxRequestBytes = 8 * 1024 * 1024;

/// Serves both agents and the sample conference website.
///
/// Pass [port] 0 to let the system choose a free one. Flutter web runs on another
/// origin, so browsers only let it call the agents from the [allowedOrigins].
Future<HttpServer> serveConference(
  Genkit ai, {
  required ModelRef model,
  int port = 8080,
  InternetAddress? host,
  List<String> allowedOrigins = const ['*'],
}) async {
  final cors = CorsOptions(
    allowedOrigins: allowedOrigins,
    allowedHeaders: const [
      'Content-Type',
      'Accept',
      'Authorization',
      'X-Genkit-Stream-Id',
    ],
  );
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
      // A chunked request does not say its length, and is not limited here.
      if (request.contentLength > _maxRequestBytes) {
        request.response.statusCode = HttpStatus.requestEntityTooLarge;
        return await request.response.close();
      }
      if (await router.handleHttpRequest(request, cors: cors)) return;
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
