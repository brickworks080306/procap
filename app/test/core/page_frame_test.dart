import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/breakpoints.dart';
import 'package:procap/core/home_shell.dart';

import '../support/pump_app.dart';

void useScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder inSideMenu(String text) => find.descendant(of: find.byType(NavigationRail), matching: find.text(text));

void main() {
  test('the three layouts split at 600 and 900 px', () {
    expect(ScreenSize.forWidth(375), ScreenSize.phone);
    expect(ScreenSize.forWidth(599), ScreenSize.phone);
    expect(ScreenSize.forWidth(600), ScreenSize.tablet);
    expect(ScreenSize.forWidth(899), ScreenSize.tablet);
    expect(ScreenSize.forWidth(900), ScreenSize.computer);
    expect(ScreenSize.forWidth(1440), ScreenSize.computer);
  });

  testWidgets('on a phone (375 px) the bottom menu shows and there is no side menu', (tester) async {
    useScreen(tester, const Size(375, 812));
    await pumpProCapApp(tester);

    expect(find.byType(ProcapDock), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  for (final (device, size, extended) in [
    ('tablet (768 px)', const Size(768, 1024), false),
    ('phone on its side', const Size(812, 375), false),
    ('computer (1440 px)', const Size(1440, 900), true),
  ]) {
    testWidgets('on a $device the side menu has the bottom menu\'s places, and the page keeps a readable width', (tester) async {
      useScreen(tester, size);
      await pumpProCapApp(tester);

      expect(find.byType(ProcapDock), findsNothing);
      expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).extended, extended);
      for (final label in ['Create', 'Feed', 'Explore', 'Tours', 'Games']) {
        expect(inSideMenu(label), findsOneWidget);
      }
      expect(tester.getSize(find.byType(Scaffold).first).width, lessThanOrEqualTo(contentMaxWidth));
      // Chat and Profile stay in the top bar, as on a phone.
      expect(find.byTooltip('Messages'), findsOneWidget);
    });
  }

  testWidgets('the side menu moves between places and lights the one shown', (tester) async {
    useScreen(tester, const Size(1440, 900));
    await pumpProCapApp(tester);

    await tester.tap(inSideMenu('Tours'));
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 2);
  });

  for (final (device, size) in [('tablet', const Size(768, 1024)), ('computer', const Size(1440, 900))]) {
    testWidgets('on a $device, tapping the word Create opens the Create menu as a centred dialog', (tester) async {
      useScreen(tester, size);
      await pumpProCapApp(tester);

      await tester.tap(inSideMenu('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Photo post'), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
    });
  }

  testWidgets('on a phone the Create menu is a bottom sheet', (tester) async {
    useScreen(tester, const Size(375, 812));
    await pumpProCapApp(tester);

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Photo post'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the computer layout meets the guidelines in ${brightness.name} mode', (tester) async {
      useScreen(tester, const Size(1024, 768));
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final handle = tester.ensureSemantics();
      await pumpProCapApp(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
