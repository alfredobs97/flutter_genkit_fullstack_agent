import 'package:conference_contract/conference_contract.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanyard/ui/design/button_edge.dart';
import 'package:lanyard/ui/design/colors.dart';
import 'package:lanyard/ui/programme/agenda_grid.dart';
import 'package:lanyard/ui/programme/talk_block.dart';
import 'package:lanyard/ui/programme/talk_tile.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';
import 'support/fakes.dart';
import 'support/test_conference.dart';

const question = Reply(
  text: 'Two talks at 09:50 fit you.',
  device: [
    (
      DeviceTools.askUser,
      {
        'question': 'Would you rather build an agent or learn about scrolling?',
        'options': ['Build an agent', 'Learn about custom scrolling effects'],
      },
    ),
  ],
);

const starFirstAgent = Reply(
  device: [
    (
      DeviceTools.updateFavorites,
      {
        'add': ['t3'],
        'remove': <String>[],
      },
    ),
  ],
);

void main() {
  setUpAll(loadFonts);

  // An overflow anywhere fails these tests.
  for (final (size, scale) in const [
    (Size(360, 640), 1.0),
    (Size(360, 640), 1.5),
    (Size(344, 882), 2.0),
  ]) {
    testWidgets('fits a phone of $size at ${scale}x text', (tester) async {
      final app = AppHarness(tester);
      await app.pump(
        size: size,
        textScale: scale,
        replies: const [
          question,
          Reply(text: 'Done'),
        ],
        open: false,
      );
      expect(find.text('Which conference are you going to?'), findsOneWidget);
      await tester.ensureVisible(find.text('Load the sample conference'));
      await app.tap(find.text('Load the sample conference'));
      expect(app.store.conference, isNotNull);

      final store = app.store..openConference(conference);
      store
        ..updateFavorites(add: ['t2', 't3', 't4', 't5'])
        ..addCommitment(
          Commitment(
            title: 'Call with the team in another country',
            start: '2026-05-20T09:00',
            end: '2026-05-20T09:30',
          ),
        );
      await tester.pumpAndSettle();
      await app.tap(find.text('Keynote: Apps That Act'));
      expect(find.textContaining('What Nora Vidal says'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await app.tap(find.text('My Day'));
      expect(find.textContaining('Clashes with'), findsWidgets);
      await tester.ensureVisible(find.text('Add commitment'));
      await app.tap(find.text('Add commitment'));
      await app.tap(find.text('Cancel'));

      await app.tap(find.text('Assistant'));
      await app.say('Plan my day');
      expect(find.text('Your call'), findsOneWidget);
      await tester.ensureVisible(find.text('Skip'));
      await tester.pump();
      await tester.tap(find.text('Skip'));
      await app.letAgentsWork();
      await tester.pumpAndSettle();
      expect(find.text('Skipped'), findsOneWidget);

      // Large text leaves no room for the label.
      await app.tap(
        scale == 1
            ? find.text('Under the hood')
            : find.byTooltip('Under the hood'),
      );
      expect(find.text('DEVICE'), findsOneWidget);
      await app.tap(find.text('Agenda'));
      await app.tap(find.byTooltip('About me'));
      expect(find.text('Interests and level'), findsOneWidget);
    });
  }

  testWidgets('stars of the agent and of the person meet on a wide screen', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(1280, 800),
      replies: const [
        starFirstAgent,
        Reply(text: 'Starred it'),
      ],
    );
    await app.tap(find.byTooltip('Add Slivers Without Tears to favorites'));
    await app.say('Star the agent talk');
    await tester.pumpAndSettle();

    expect(app.store.favoriteTalkIds, {'t3', 't4'});
    expect(
      find.byTooltip('Remove Your First Full-Stack Agent from favorites'),
      findsOneWidget,
    );
    expect(find.text('Added by assistant'), findsOneWidget);
    expect(find.text('Clash'), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp('Clash')), findsWidgets);

    await app.tap(find.text('Undo'));
    expect(app.store.favoriteTalkIds, {'t4'});
    expect(find.text('Added by assistant'), findsNothing);
    semantics.dispose();
  });

  testWidgets('shows what the agent changed, even behind the chat', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(412, 915),
      replies: const [
        starFirstAgent,
        Reply(text: 'Starred it'),
      ],
    );
    await app.tap(find.byTooltip('Search and filter'));
    await tester.enterText(AppHarness.search, 'slivers');
    await app.tap(find.text('Assistant'));
    await app.say('Star the agent talk');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('My Day, 1 starred'), findsOneWidget);
    await app.tap(find.text('Show in agenda'));
    // A narrow column only has room for the icon.
    expect(find.byTooltip('Added by assistant').hitTestable(), findsOneWidget);
    expect(find.text('Added by assistant'), findsNothing);
    app.store.updateFavorites(add: ['t4']);
    await tester.pumpAndSettle();
    expect(find.text('Clash'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Your First Full-Stack Agent'),
          matching: find.byType(TalkBlock),
        ),
        matching: find.text('09:50-10:30'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('keeps times and titles on one line with the text of Android', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(443, 994),
      textScaler: const AndroidTextScaler(),
    );
    double lines(String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      return paragraph.size.height /
          paragraph.getFullHeightForCaret(const TextPosition(offset: 0));
    }

    expect(lines('09:00'), lessThan(1.5));
    await app.tap(find.text('Assistant'));
    expect(find.byTooltip('Under the hood'), findsOneWidget);
  });

  for (final (size, scale) in const [
    (Size(360, 915), 1.0),
    (Size(443, 994), 1.3),
  ]) {
    testWidgets('narrow columns at $size hold a clash, a time and the agent', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.pump(
        size: size,
        textScale: scale,
        replies: const [
          starFirstAgent,
          Reply(text: 'Starred it'),
        ],
      );
      app.store.updateFavorites(add: ['t4', 't5', 't6', 't9', 't10', 't11']);
      await app.tap(find.text('Assistant'));
      await app.say('Star the agent talk');
      await tester.pumpAndSettle();
      await app.tap(find.text('Agenda'));
      expect(find.byType(AgendaGrid), findsOneWidget);
      expect(find.text('Clash').hitTestable(), findsWidgets);
      expect(
        find.byTooltip('Added by assistant').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('09:50-10:30'), findsNWidgets(2));
    });
  }

  testWidgets('shows the whole title of the import on a phone', (tester) async {
    final app = AppHarness(tester);
    await app.pump(size: const Size(402, 874));
    await app.tap(find.byTooltip('Open another conference'));
    final title = tester.renderObject<RenderParagraph>(
      find.text('Open another conference'),
    );
    expect(title.didExceedMaxLines, isFalse);
  });

  testWidgets('large text stays inside the round corners of a button', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.pump(size: const Size(402, 874), textScale: 2);
    await app.tap(find.text('Assistant'));
    final button = find.widgetWithText(
      OutlinedButton,
      'Which talks are good for meeting people?',
    );
    final edge = const ButtonEdge(side: BorderSide(width: 2))
        .getInnerPath(tester.getRect(button));
    final text = tester.getRect(
      find.descendant(of: button, matching: find.byType(Text)),
    );
    expect(edge.contains(text.topLeft), isTrue);
    expect(edge.contains(text.bottomLeft), isTrue);
  });

  testWidgets('the largest text of iOS does not break words', (tester) async {
    final app = AppHarness(tester);
    await app.pump(size: const Size(402, 874), textScale: 3.1);
    for (final title in ['Widget Days', 'Registration and coffee']) {
      final text = tester.renderObject<RenderParagraph>(find.text(title));
      expect(text.didExceedMaxLines, isFalse);
      for (final word in title.split(' ')) {
        final start = title.indexOf(word);
        final boxes = text.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + word.length),
        );
        expect(boxes, hasLength(1), reason: word);
      }
    }
  });

  testWidgets('the import fills a phone, also behind the status bar', (
    tester,
  ) async {
    final app = AppHarness(tester);
    tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
    await app.pump(size: const Size(402, 874));
    await app.tap(find.byTooltip('Open another conference'));
    final page = find.ancestor(
      of: find.text('Open another conference'),
      matching: find.byType(Scaffold),
    );
    expect(tester.getSize(page.first), const Size(402, 874));
    expect(
      tester.getTopLeft(find.text('Open another conference')).dy,
      greaterThan(62),
    );
  });

  testWidgets('a new message brings the end of the chat back', (tester) async {
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(402, 600),
      replies: [
        Reply(text: 'Long answer. ' * 50),
        question,
      ],
    );
    await app.tap(find.text('Assistant'));
    await app.say('Plan my day');
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(200, 200), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('Plan my day').hitTestable(), findsOneWidget);
    await app.say('And now?');
    expect(find.text('Skip').hitTestable(), findsOneWidget);
  });

  testWidgets('the log shows input and output from the left edge', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(443, 994),
      replies: const [
        starFirstAgent,
        Reply(text: 'Starred it'),
      ],
    );
    await app.tap(find.text('Assistant'));
    await app.say('Star the agent talk');
    await tester.pumpAndSettle();
    await app.tap(find.text('Under the hood'));
    await app.tap(find.text('updateFavorites'));
    expect(
      tester.getTopLeft(find.textContaining('Input')).dx,
      tester.getTopLeft(find.text('updateFavorites')).dx,
    );
  });

  testWidgets('imports a website and reviews it before replacing', (
    tester,
  ) async {
    final other = testConference(DateTime(2026, 6, 1));
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(360, 640),
      replies: [
        Reply(
          text: 'I found the programme.',
          server: [
            ('fetchPage', {'url': 'https://a.b/schedule'}, {'title': 'x'}),
          ],
          state: ImporterState(conference: other).toJson(),
        ),
      ],
    );
    await app.tap(find.byTooltip('Open another conference'));
    await tester.enterText(find.byType(TextField).last, 'a.b');
    await tester.tap(find.text('Read the agenda'));
    await app.letAgentsWork();
    await tester.pumpAndSettle();
    expect(find.text('Widget Days, 18 sessions'), findsOneWidget);
    expect(find.text('Read https://a.b/schedule'), findsOneWidget);
    expect(app.store.conference!.toJson(), conference.toJson());

    await tester.ensureVisible(find.text('Use this agenda'));
    await tester.pumpAndSettle();
    await app.tap(find.text('Use this agenda'));
    expect(app.store.conference!.toJson(), other.toJson());
    expect(find.text('Open another conference'), findsNothing);
  });

  for (final size in const [Size(443, 994), Size(744, 1133), Size(1280, 800)]) {
    testWidgets('the importer can ask in its dialog at $size', (tester) async {
      final app = AppHarness(tester);
      await app.pump(
        size: size,
        replies: const [
          question,
          Reply(text: 'Done'),
        ],
      );
      await app.tap(find.byTooltip('Open another conference'));
      await tester.enterText(find.byType(TextField).last, 'a.b');
      await tester.tap(find.text('Read the agenda'));
      await app.letAgentsWork();
      await tester.tap(find.text('Build an agent'));
      await app.letAgentsWork();
      expect(find.text('You said: Build an agent'), findsOneWidget);
    });
  }

  testWidgets('says what the agent forgot and what undo cannot do', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(1280, 800),
      replies: const [
        Reply(
          device: [
            (
              DeviceTools.updateFavorites,
              {
                'add': <String>[],
                'remove': ['t3'],
              },
            ),
          ],
        ),
        Reply(failure: 'Broken'),
      ],
    );
    app.store.updateFavorites(add: ['t3']);
    await app.store.scheduleReminders(['t3'], minutesBefore: 10);
    await app.say('Remove it');
    await tester.pumpAndSettle();
    expect(find.textContaining('Reminder removed.'), findsOneWidget);
    expect(find.textContaining('does not remember'), findsOneWidget);
  });

  testWidgets('shows a conference with 400 sessions one day at a time', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(360, 640),
      conference: Conference(
        name: 'Huge',
        sourceUrl: '',
        talks: [
          for (var i = 0; i < 400; i++)
            Talk(
              id: 't${i + 1}',
              title: 'Talk ${i + 1}',
              speakers: ['Speaker $i'],
              start: '2026-05-2${i ~/ 100}T${10 + i % 100 ~/ 20}:00',
              end: '2026-05-2${i ~/ 100}T${10 + i % 100 ~/ 20}:45',
              room: 'Room ${i % 20}',
              isBreak: false,
            ),
        ],
      ),
    );
    expect(find.byType(TalkTile), findsNWidgets(100));
    await tester.ensureVisible(find.text('Sat 23 May'));
    await app.tap(find.text('Sat 23 May'));
    expect(find.text('Talk 301'), findsOneWidget);

    app.store.updateFavorites(add: [for (final t in app.store.talks) t.id]);
    await app.tap(find.text('My Day'));
    expect(find.byType(TalkTile).evaluate().length, lessThan(30));
  });

  testWidgets('filters by text and room', (tester) async {
    final app = AppHarness(tester);
    await app.pump(size: const Size(1280, 800));
    await tester.enterText(AppHarness.search, 'agent');
    await tester.pump();
    expect(find.text('Your First Full-Stack Agent'), findsOneWidget);
    expect(find.text('Slivers Without Tears'), findsNothing);
    await app.tap(find.text('Room'));
    await app.tap(find.widgetWithText(MenuItemButton, 'The Loft'));
    expect(find.text('Your First Full-Stack Agent'), findsNothing);
    expect(find.text('Meet the Agent Builders'), findsOneWidget);
  });

  testWidgets('everything works with only a keyboard', (tester) async {
    final app = AppHarness(tester);
    await app.pump(
      size: const Size(1280, 800),
      replies: const [
        question,
        starFirstAgent,
        Reply(text: 'Starred it'),
      ],
    );
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    Future<void> tabTo(String title) async {
      for (var i = 0; i < 60; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final field = primaryFocus!.context!
            .findAncestorWidgetOfExactType<TextField>();
        if (field?.decoration?.hintText == title) return;
        final text = find.text(title);
        if (text.evaluate().isEmpty) continue;
        if (Focus.of(tester.element(text.first)).hasPrimaryFocus) return;
      }
      fail('Tab never reached "$title"');
    }

    await tabTo('Keynote: Apps That Act');
    await press(LogicalKeyboardKey.enter);
    expect(find.text('Star this talk'), findsOneWidget);
    await tabTo('Star this talk');
    await press(LogicalKeyboardKey.enter);
    expect(app.store.favoriteTalkIds, {'t2'});
    await press(LogicalKeyboardKey.escape);
    expect(find.text('Remove star'), findsNothing);

    await tabTo('Ask about your day');
    tester.testTextInput.enterText('Plan my day');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await app.letAgentsWork();
    await tabTo('Build an agent');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await app.letAgentsWork();
    await tester.pumpAndSettle();
    expect(app.store.favoriteTalkIds, {'t2', 't3'});
    await tabTo('Undo');
    await press(LogicalKeyboardKey.enter);
    expect(app.store.favoriteTalkIds, {'t2'});
  });

  test('dark text is readable on every pastel fill', () {
    for (final fill in [...Pastel.rooms, Pastel.amber, Pastel.grey]) {
      final contrast =
          (fill.computeLuminance() + 0.05) / (ink.computeLuminance() + 0.05);
      expect(contrast, greaterThan(4.5), reason: '$fill');
    }
  });

  for (final brightness in Brightness.values) {
    for (final size in const [Size(412, 915), Size(1280, 800)]) {
      testWidgets('meets the guidelines at $size in ${brightness.name}', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final app = AppHarness(tester);
        await app.pump(
          size: size,
          brightness: brightness,
          // The guideline cannot measure text on the stripes of a break.
          conference: Conference(
            name: conference.name,
            sourceUrl: conference.sourceUrl,
            talks: [
              for (final talk in conference.talks)
                if (!talk.isBreak) talk,
            ],
          ),
          replies: const [starFirstAgent, question],
        );
        app.store.updateFavorites(add: ['t2', 't4']);
        await tester.pumpAndSettle();
        Future<void> check() async {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        }

        await check();
        if (size.width < 600) await app.tap(find.text('Assistant'));
        await app.say('Plan my day');
        await tester.pumpAndSettle();
        await check();
        semantics.dispose();
      });
    }
  }
}
