import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/core/procap_top_bar.dart';

import '../support/pump_app.dart';

void main() {
  const tabs = ['Feed', 'Explore', 'Tours', 'Games'];

  testWidgets('opens on the Feed, with the floating menu and the top bar', (tester) async {
    await pumpProCapApp(tester);

    expect(find.byType(ProcapDock), findsOneWidget);
    expect(find.byType(ProcapTopBar), findsOneWidget);
    expect(find.text('PROCAP'), findsOneWidget);
    for (final label in [...tabs, 'Create']) {
      expect(find.descendant(of: find.byType(ProcapDock), matching: find.byTooltip(label)), findsOneWidget);
    }
    for (final label in ['Messages', 'Notifications', 'Profile']) {
      expect(find.descendant(of: find.byType(ProcapTopBar), matching: find.byTooltip(label)), findsOneWidget);
    }
    expect(find.text('Your story'), findsOneWidget, reason: 'the Feed opens first, with the Stories row');
  });

  testWidgets('each tab opens its own screen, and the lit icon follows', (tester) async {
    await pumpProCapApp(tester);

    await tester.tap(find.byTooltip('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Photos from everyone on ProCap.'), findsOneWidget, reason: "Explore is everyone's photos as pins");

    await tester.tap(find.byTooltip('Tours'));
    await tester.pumpAndSettle();
    expect(find.text('No property tours yet.'), findsOneWidget, reason: 'Tours, with no tours to show');

    await tester.tap(find.byTooltip('Games'));
    await tester.pumpAndSettle();
    expect(find.text('Featured'), findsOneWidget);
    final games = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.sports_esports_outlined));
    expect(games.isSelected, isTrue);

    await tester.tap(find.byTooltip('Feed'));
    await tester.pumpAndSettle();
    expect(find.text('Your story'), findsOneWidget, reason: 'back on the Feed');
  });

  testWidgets('Create offers gallery, camera, a video tour, a text post and a byte; Write a post opens the composer', (tester) async {
    await pumpProCapApp(tester);

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    for (final option in ['Upload from gallery', 'Take a photo', 'Video tour', 'Write a post', 'Drop a byte']) {
      expect(find.descendant(of: find.byType(BottomSheet), matching: find.text(option)), findsOneWidget);
    }
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Write a post')));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget, reason: 'the composer is open');
  });

  testWidgets('Profile and Messages open over the tabs, and Back returns', (tester) async {
    await pumpProCapApp(tester);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsOneWidget, reason: 'your own profile opened');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Messages'));
    await tester.pumpAndSettle();
    expect(find.text('Messages'), findsOneWidget, reason: 'the Messages page, with its big title');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('the top bar switches between day and night', (tester) async {
    await pumpProCapApp(tester);
    expect(Theme.of(tester.element(find.byType(ProcapDock))).brightness, Brightness.light);

    await tester.tap(find.byTooltip('Night mode'));
    await tester.pumpAndSettle();

    expect(Theme.of(tester.element(find.byType(ProcapDock))).brightness, Brightness.dark);
    expect(find.byTooltip('Day mode'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('meets touch-target, label and contrast guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester);

      for (final label in tabs) {
        await tester.tap(find.byTooltip(label));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    });
  }

  testWidgets('a phone set to Hindi still works, falling back to English text', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('hi')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await pumpProCapApp(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(ProcapDock), findsOneWidget);
  });
}
