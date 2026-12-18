import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/core/wide_layout.dart';

import '../support/pump_app.dart';

void useScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('on a phone the bottom menu shows and there is no side menu', (tester) async {
    useScreen(tester, const Size(390, 844));
    await pumpProCapApp(tester);

    expect(find.byType(ProcapDock), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  for (final (device, size) in [('tablet', const Size(768, 1024)), ('laptop', const Size(1440, 900))]) {
    testWidgets('on a $device a side menu with words replaces the bottom menu, and screens keep a readable width', (tester) async {
      useScreen(tester, size);
      await pumpProCapApp(tester);

      expect(find.byType(ProcapDock), findsNothing);
      for (final label in ['Create', 'Feed', 'Explore', 'Tours', 'Games', 'Chat', 'Profile']) {
        expect(find.descendant(of: find.byType(NavigationRail), matching: find.text(label)), findsOneWidget);
      }
      expect(tester.getSize(find.byType(Scaffold).first).width, lessThanOrEqualTo(contentMaxWidth));

      await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Profile')));
      await tester.pumpAndSettle();
      expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 5);
      expect(find.text('Edit profile'), findsOneWidget);
    });
  }

  testWidgets('Create in the side menu opens the Create menu', (tester) async {
    useScreen(tester, const Size(1440, 900));
    await pumpProCapApp(tester);

    await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Create')));
    await tester.pumpAndSettle();
    expect(find.text('Photo post'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the wide layout meets the guidelines in ${brightness.name} mode', (tester) async {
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
