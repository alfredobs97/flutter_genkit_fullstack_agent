import 'dart:ui';

import 'package:conference_contract/conference_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanyard/ui/assistant/assistant_panel.dart';
import 'package:lanyard/ui/assistant/under_the_hood.dart';
import 'package:lanyard/ui/design/layout.dart';
import 'package:lanyard/ui/home/navigation.dart';
import 'package:lanyard/ui/programme/agenda_grid.dart';
import 'package:lanyard/ui/programme/my_day_page.dart';
import 'package:lanyard/ui/programme/talk_block.dart';
import 'package:lanyard/ui/programme/talk_details.dart';
import 'package:lanyard/ui/programme/talk_tile.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';
import 'support/fakes.dart';
import 'support/test_conference.dart';

const flat = DisplayFeatureState.postureFlat;

const ask = Reply(
  device: [
    (
      DeviceTools.askUser,
      {
        'question': 'Which one?',
        'options': ['First', 'Second'],
      },
    ),
  ],
);

// Pixel 9 Pro Fold.
const foldClosed = Size(443, 994);
const foldOpen = Size(852, 883);
const foldCrease = Rect.fromLTRB(426, 0, 426, 883);

void main() {
  setUpAll(loadFonts);

  final bar = find.byType(HomeBar);
  final rail = find.byType(NavigationRail);
  final grid = find.byType(AgendaGrid);
  final list = find.byType(TalkTile);
  final chat = find.byType(AssistantPanel);
  final badge = find.byType(TalkDetails);

  final fiveRooms = withRooms(
    conference,
    (talk) => 'Room ${int.parse(talk.id.substring(1)) % 5}',
  );

  WindowLayout layout(WidgetTester tester) =>
      layoutOf(tester.element(find.byType(Scaffold).first));

  group('chooses', () {
    for (final (size, feature, expected) in [
      (const Size(344, 882), null, WindowLayout.compact),
      (const Size(412, 915), null, WindowLayout.compact),
      (foldClosed, null, WindowLayout.compact),
      (const Size(466, 678), null, WindowLayout.compact),
      (const Size(844, 390), null, WindowLayout.short),
      (
        const Size(673, 841),
        fold(const Rect.fromLTWH(336.5, 0, 0, 841), state: flat),
        WindowLayout.book,
      ),
      (
        const Size(673, 841),
        fold(const Rect.fromLTWH(336.5, 0, 0, 841)),
        WindowLayout.book,
      ),
      (foldOpen, fold(foldCrease, state: flat), WindowLayout.book),
      (foldOpen, fold(foldCrease), WindowLayout.book),
      (
        const Size(720, 800),
        fold(const Rect.fromLTWH(350, 0, 20, 800)),
        WindowLayout.book,
      ),
      (
        const Size(841, 673),
        fold(const Rect.fromLTWH(0, 336.5, 841, 0)),
        WindowLayout.tabletop,
      ),
      (
        const Size(412, 915),
        fold(const Rect.fromLTWH(0, 457, 412, 0)),
        WindowLayout.tabletop,
      ),
      (
        const Size(412, 915),
        fold(const Rect.fromLTWH(0, 457, 412, 0), state: flat),
        WindowLayout.compact,
      ),
      (const Size(744, 1133), null, WindowLayout.medium),
      (const Size(951, 669), null, WindowLayout.expanded),
      (const Size(1024, 768), null, WindowLayout.expanded),
      (const Size(1280, 800), null, WindowLayout.large),
      (const Size(1280, 680), null, WindowLayout.expanded),
      (const Size(1920, 1080), null, WindowLayout.wall),
    ]) {
      testWidgets('${expected.name} for $size, ${feature?.state}', (
        tester,
      ) async {
        final app = AppHarness(tester);
        await app.pump(size: size, fold: feature);
        app.store.updateFavorites(add: ['t2', 't3', 't5']);
        await tester.pumpAndSettle();
        expect(layout(tester), expected);
        expect(bar, expected == WindowLayout.compact ? findsOne : findsNothing);

        if (feature == null || expected == WindowLayout.compact) return;
        // Nothing to tap or to read may cross the fold.
        final bounds = feature.bounds;
        for (final element in [
          ...find.bySubtype<ButtonStyleButton>().evaluate(),
          ...find.byType(IconButton).evaluate(),
          ...find.byType(TextField).evaluate(),
          ...find.byType(Scrollable).evaluate(),
          ...chat.evaluate(),
        ]) {
          // What scrolls is cut off at the edge of its scroll view.
          final parent = element.findAncestorWidgetOfExactType<Scrollable>();
          if (parent != null) continue;
          final box = element.renderObject! as RenderBox;
          final rect = box.localToGlobal(Offset.zero) & box.size;
          expect(rect.overlaps(bounds), isFalse, reason: '$element at $rect');
        }
      });
    }
  });

  group('arranges', () {
    testWidgets('a phone with a grid, and a chat above the bar', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(412, 915));
      expect(grid, findsOneWidget);
      await app.tap(find.text('Assistant'));
      final barTop = tester.getRect(find.byType(HomeBar)).top;
      expect(tester.getRect(chat).bottom, lessThanOrEqualTo(barTop));

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(bar, findsNothing);
      expect(tester.getRect(AppHarness.composer).bottom, lessThan(615));
    });

    testWidgets('a phone with a list when there are many rooms', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(412, 915), conference: fiveRooms);
      expect(grid, findsNothing);
      expect(list, findsWidgets);
      // The last talk can be scrolled away from the bar.
      await tester.drag(list.first, const Offset(0, -5000));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(list.last).bottom,
        lessThanOrEqualTo(tester.getRect(bar).top),
      );
    });

    testWidgets('a landscape phone with a rail and one page', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(844, 390));
      expect(rail, findsOneWidget);
      expect(grid, findsOneWidget);
      expect(chat, findsNothing);
    });

    testWidgets('a foldable with one pane on each side', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: foldOpen, fold: fold(foldCrease));
      expect(tester.getRect(grid).right, lessThanOrEqualTo(426));
      expect(tester.getRect(chat).left, greaterThanOrEqualTo(426));
      expect(rail, findsNothing);
    });

    testWidgets('a half open foldable, also while typing', (tester) async {
      final app = AppHarness(tester);
      await app.pump(
        size: const Size(841, 673),
        fold: fold(const Rect.fromLTWH(0, 336.5, 841, 0)),
      );
      expect(tester.getRect(AppHarness.composer).top, greaterThan(336.5));

      await tester.enterText(AppHarness.composer, 'A draft');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      final typing = find.widgetWithText(TextField, 'A draft');
      expect(tester.getRect(typing).bottom, lessThan(336.5));
      expect(
        primaryFocus!.context!.findAncestorWidgetOfExactType<TextField>(),
        tester.widget(typing),
      );
    });

    testWidgets('a tablet with grid and dock', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(744, 1133));
      expect(rail, findsOneWidget);
      expect(
        tester.getRect(grid).bottom,
        lessThanOrEqualTo(tester.getRect(chat).top),
      );
      expect(AppHarness.composer.hitTestable(), findsOneWidget);
    });

    testWidgets('a landscape tablet by its real width', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(951, 669), conference: fiveRooms);
      expect(list, findsWidgets);
      expect(chat, findsOneWidget);
      await app.resize(const Size(1280, 680));
      expect(grid, findsOneWidget);
      expect(chat, findsOneWidget);
    });

    testWidgets('a laptop with grid, talk and chat', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(1280, 800));
      await app.tap(find.text('Slivers Without Tears'));
      expect(grid, findsOneWidget);
      expect(badge, findsOneWidget);
      expect(chat, findsOneWidget);
    });

    testWidgets('a wall with everything', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(1920, 1080));
      await app.tap(find.text('Slivers Without Tears'));
      for (final pane in [
        find.byType(MyDayPage),
        grid,
        badge,
        find.byType(UnderTheHood),
        chat,
      ]) {
        expect(pane, findsOneWidget);
      }
      expect(rail, findsNothing);
    });
  });

  testWidgets('a foldable keeps everything when it opens and closes', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.pump(
      size: foldClosed,
      replies: const [
        ask,
        Reply(text: 'Done'),
      ],
    );
    await app.tap(find.byTooltip('Search and filter'));
    await tester.enterText(AppHarness.search, 'agent');
    await app.tap(find.text('Your First Full-Stack Agent'));
    expect(badge, findsOneWidget);

    // The open sheet becomes the right pane.
    await app.resize(foldOpen, fold: fold(foldCrease, state: flat));
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.getRect(badge).left, greaterThan(426));

    await app.tap(find.text('Assistant'));
    await app.say('Plan my day');
    await tester.enterText(
      find.widgetWithText(TextField, 'Something else'),
      'Half an answer',
    );
    await tester.enterText(AppHarness.composer, 'Half a draft');
    final draft = tester
        .widget<TextField>(find.widgetWithText(TextField, 'Half a draft'))
        .controller!;
    draft.selection = const TextSelection.collapsed(offset: 4);

    await app.resize(foldClosed);
    expect(badge, findsNothing, reason: 'no surprise sheet');
    expect(find.text('agent'), findsOneWidget);
    expect(
      tester
          .widgetList<TalkBlock>(find.byType(TalkBlock))
          .where((it) => it.selected),
      hasLength(1),
    );
    await tester.tap(find.text('Assistant'));
    await tester.pump();
    expect(find.text('Half an answer'), findsOneWidget);

    await app.resize(foldOpen, fold: fold(foldCrease));
    expect(find.text('Half a draft'), findsOneWidget);
    expect(find.text('Half an answer'), findsOneWidget);
    expect(draft.selection.baseOffset, 4);
    expect(app.agents.planner.busy, isTrue);
    expect(app.agents.planner.isWaitingForPerson, isTrue);

    await app.resize(foldClosed);
    await tester.tap(find.text('First'));
    await app.letAgentsWork();
    await tester.pumpAndSettle();
    expect(find.text('You said: First'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('a question does not take away a talk in use', (tester) async {
    final app = AppHarness(tester);
    await app.pump(
      size: foldOpen,
      fold: fold(foldCrease),
      replies: const [ask],
    );
    app.agents.planner.send('Plan my day');
    await tester.tap(find.text('Slivers Without Tears'));
    await tester.pump(const Duration(seconds: 1));
    Focus.of(tester.element(find.text('Star this talk'))).requestFocus();
    await tester.pump();
    await app.letAgentsWork();
    expect(badge, findsOneWidget);
    await tester.tap(find.text('Needs you'));
    await tester.pump();
    expect(find.text('Which one?'), findsOneWidget);
  });

  testWidgets('the first visible talk stays visible', (tester) async {
    final app = AppHarness(tester);
    await app.pump(size: const Size(1280, 800));
    const title = 'On-Device Models: When and Why';
    await tester.drag(grid, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(
      find.text('Your First Full-Stack Agent').hitTestable(),
      findsNothing,
    );
    expect(find.text(title).hitTestable(), findsOneWidget);
    await app.resize(const Size(1024, 768));
    expect(find.text(title).hitTestable(), findsOneWidget);
    await app.resize(const Size(412, 915));
    expect(find.text(title).hitTestable(), findsOneWidget);

    // Starring must not scroll.
    final before = tester.getTopLeft(find.text(title));
    app.store.updateFavorites(add: ['t11']);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(title)), before);
  });

  group('is a list', () {
    Conference room(String? Function(Talk talk) roomOf) =>
        withRooms(conference, roomOf);
    for (final (name, conference) in [
      ('with one room', room((_) => 'Auditorium')),
      ('without rooms', room((_) => null)),
      (
        'with two talks at once in one room',
        room((talk) => talk.room == 'The Loft' ? 'Main Stage' : talk.room),
      ),
      ('with a talk of five minutes', hardConference(shortest: 5)),
    ]) {
      testWidgets(name, (tester) async {
        final app = AppHarness(tester);
        await app.pump(size: const Size(1280, 800), conference: conference);
        expect(grid, findsNothing);
        expect(list, findsWidgets);
      });
    }

    testWidgets('when the person prefers it', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: const Size(1280, 800));
      await app.tap(find.byTooltip('Show as list'));
      expect(grid, findsNothing);
      await app.tap(find.byTooltip('Show as grid'));
      expect(grid, findsOneWidget);
    });
  });

  for (final size in const [
    Size(344, 882),
    Size(844, 390),
    Size(1280, 800),
    Size(1920, 1080),
  ]) {
    testWidgets('copes with an awkward conference at $size', (tester) async {
      final app = AppHarness(tester);
      await app.pump(size: size, conference: hardConference());
      app.store.updateFavorites(add: ['h1', 'h2', 'h3', 'h4']);
      await tester.pumpAndSettle();
      await app.tap(find.textContaining('A very long title').last);
      expect(badge, findsOneWidget);
      await app.tap(find.byTooltip('Close talk'));
      if (size.width > 1000) {
        expect(find.text('Room not announced'), findsOneWidget);
      }
      await app.tap(find.text('Tue 2 Mar').first);
      expect(find.text('Second day'), findsWidgets);
      expect(find.text('Bolt'), findsNothing);
    });
  }
}
