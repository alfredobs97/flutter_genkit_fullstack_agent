import 'dart:async';
import 'dart:isolate';

/// Runs [work] in another isolate and kills it when [limit] is over.
///
/// A plain `timeout` can't stop synchronous work, which also blocks every other
/// request. Throws a [TimeoutException] when the time is over, and a
/// [RemoteError] when [work] fails.
Future<T> runWithDeadline<T>(T Function() work, Duration limit) async {
  final port = ReceivePort();
  Isolate? isolate;
  try {
    isolate = await Isolate.spawn(_run<T>, (
      port.sendPort,
      work,
    ), onError: port.sendPort);
    return switch (await port.first.timeout(limit)) {
      (final T result,) => result,
      [final error, final stackTrace] => throw RemoteError(
        '$error',
        '$stackTrace',
      ),
      final other => throw StateError('Unexpected message: $other'),
    };
  } finally {
    isolate?.kill(priority: Isolate.immediate);
    port.close();
  }
}

/// A record marks the result, because errors arrive as a list.
void _run<T>((SendPort, T Function()) message) {
  final (port, work) = message;
  Isolate.exit(port, (work(),));
}
