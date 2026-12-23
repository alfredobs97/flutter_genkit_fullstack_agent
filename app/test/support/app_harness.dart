import 'dart:io';
import 'dart:ui';

import 'package:conference_contract/conference_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanyard/agent/agents.dart';
import 'package:lanyard/data/conference_store.dart';
import 'package:lanyard/main.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

/// The whole app in a window of any size, with scripted agents.
class AppHarness {
  AppHarness(this.tester);

  final WidgetTester tester;
  late ConferenceStore store;
  late Agents agents;

  Future<void> pump({
    required Size size,
    DisplayFeature? fold,
    double textScale = 1,
    TextScaler? textScaler,
    Brightness brightness = Brightness.light,
    List<Reply> replies = const [],
    Conference? conference,
    bool open = true,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    _setWindow(size, fold);
    store = await createStore(open: open);
    if (conference != null) store.openConference(conference);
    agents = createAgents(store, FakeServer(replies));
    addTearDown(agents.dispose);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: LanyardApp(agents: agents),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void _setWindow(Size size, DisplayFeature? fold) => tester.view
    ..physicalSize = size
    ..displayFeatures = [?fold];

  Future<void> resize(Size size, {DisplayFeature? fold}) async {
    _setWindow(size, fold);
    // A busy agent animates forever, so do not wait for it to settle.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> say(String text) async {
    await tester.enterText(composer, text);
    await tester.tap(find.byTooltip('Send'));
    await letAgentsWork();
  }

  /// The HTTP client needs the real event loop, not the fake one of the tester.
  Future<void> letAgentsWork() async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(settle);
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  static final composer = find.widgetWithText(TextField, 'Ask about your day');
  static final search = find.widgetWithText(TextField, 'Search');
}

/// Android 14 and later, with the font size at 130%: small text grows more
/// than big text. The sizes come from its `FontScaleConverterFactory`.
class AndroidTextScaler extends TextScaler {
  const AndroidTextScaler();

  static const _sizes = [
    (0.0, 0.0),
    (8.0, 10.4),
    (10.0, 13.0),
    (12.0, 15.6),
    (14.0, 18.8),
    (18.0, 21.6),
    (20.0, 23.6),
    (24.0, 26.4),
    (30.0, 30.0),
    (100.0, 100.0),
  ];

  @override
  double scale(double fontSize) {
    for (final (index, (size, scaled)) in _sizes.indexed.skip(1)) {
      if (fontSize > size) continue;
      final (lastSize, lastScaled) = _sizes[index - 1];
      final part = (fontSize - lastSize) / (size - lastSize);
      return lastScaled + part * (scaled - lastScaled);
    }
    return fontSize;
  }

  @override
  double get textScaleFactor => 1.3;
}

DisplayFeature fold(
  Rect bounds, {
  DisplayFeatureState state = DisplayFeatureState.postureHalfOpened,
}) => DisplayFeature(
  bounds: bounds,
  type: bounds.shortestSide > 0
      ? DisplayFeatureType.hinge
      : DisplayFeatureType.fold,
  state: state,
);

/// Without the real fonts, every letter is a square and nothing fits.
Future<void> loadFonts() async {
  for (final (family, file) in [
    ('Figtree', 'Figtree-Variable'),
    ('DM Mono', 'DMMono-Medium'),
  ]) {
    final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}
