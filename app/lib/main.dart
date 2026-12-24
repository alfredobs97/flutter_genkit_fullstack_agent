import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_material/marionette_material.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'agent/agents.dart';
import 'data/conference_store.dart';
import 'data/reminders.dart';
import 'ui/design/theme.dart';
import 'ui/home/home_page.dart';

Future<void> main() async {
  if (kDebugMode) {
    _letCodingAgentsIn();
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Figtree', 'DMMono']) {
      final text = await rootBundle.loadString('assets/fonts/$font-OFL.txt');
      yield LicenseEntryWithLineBreaks([font], text);
    }
  });
  final store = ConferenceStore(
    await SharedPreferences.getInstance(),
    LocalReminders(),
  );
  runApp(LanyardApp(agents: Agents(store, serverUrl: _serverUrl)));
}

/// Lets a coding agent see and use this app, see docs/verification.md.
/// This has nothing to do with the agents of the app itself.
void _letCodingAgentsIn() {
  final logs = PrintLogCollector();
  MarionetteBinding.ensureInitialized(
    MarionetteConfiguration(logCollector: logs).withMaterialUi(),
  );
  final printToConsole = debugPrint;
  debugPrint = (message, {wrapWidth}) {
    logs.addLog(message ?? '');
    printToConsole(message, wrapWidth: wrapWidth);
  };
  // `flutter run` takes these before they reach debugPrint.
  FlutterError.onError = (details) {
    logs.addLog('$details');
    FlutterError.presentError(details);
  };
}

/// Override with `--dart-define=SERVER_URL=http://192.168.1.20:8080`.
String get _serverUrl {
  const fromEnvironment = String.fromEnvironment('SERVER_URL');
  if (fromEnvironment.isNotEmpty) return fromEnvironment;
  // On the Android emulator, localhost is the emulator itself.
  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080';
}

class LanyardApp extends StatelessWidget {
  const LanyardApp({super.key, required this.agents});

  final Agents agents;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Lanyard',
    debugShowCheckedModeBanner: false,
    theme: lightTheme,
    darkTheme: darkTheme,
    home: HomePage(agents: agents),
  );
}
