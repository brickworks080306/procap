import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/levels/levels_repository.dart';

import '../../support/fake_levels_repository.dart';
import '../../support/pump_app.dart';

/// Courses, from your own profile: locked below Platinum with the way to Platinum, the course studio from Platinum up.
void main() {
  const bronze = MyLevel(points: 480, level: 2, levelMin: 200, nextMin: 600, streakDays: 0, longestDays: 0);
  const gold = MyLevel(points: 1500, level: 4, levelMin: 1500, nextMin: 4000, streakDays: 0, longestDays: 0);
  const platinum = MyLevel(points: 4000, level: 5, levelMin: 4000, nextMin: 10000, streakDays: 0, longestDays: 0);

  Future<void> openCourses(WidgetTester tester, MyLevel level, {bool hindi = false}) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, levels: FakeLevelsRepository(level: level), savedSettings: hindi ? const {'language': 'hi'} : finishedSetupSettings);
    await tester.tap(navButton(hindi ? 'प्रोफ़ाइल' : 'Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, hindi ? 'कोर्स' : 'Courses'));
    await tester.pumpAndSettle();
  }

  testWidgets('below Platinum, Courses is locked and shows the points left to Platinum', (tester) async {
    await openCourses(tester, bronze);

    expect(find.text('Reach Platinum to unlock selling courses'), findsOneWidget);
    expect(find.text('480 of 4,000 points'), findsOneWidget);
    expect(find.text('3,520 points to go'), findsOneWidget);
    expect(find.text('Create a course'), findsNothing, reason: 'only Platinum and up can make courses');
    await tester.scrollUntilVisible(find.text('See how to earn points'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(3), reason: 'every Platinum perk is locked');
    await tester.tap(find.text('See how to earn points'));
    await tester.pumpAndSettle();
    expect(find.text('Levels'), findsOneWidget);
  });

  testWidgets('Gold is still locked: selling courses waits for Platinum', (tester) async {
    await openCourses(tester, gold);

    expect(find.text('Reach Platinum to unlock selling courses'), findsOneWidget);
    expect(find.text('2,500 points to go'), findsOneWidget);
    expect(find.text('Create a course'), findsNothing);
  });

  testWidgets('from Platinum up, Courses is the course studio', (tester) async {
    await openCourses(tester, platinum);

    expect(find.text('You can sell courses'), findsOneWidget);
    expect(find.text('Reach Platinum to unlock selling courses'), findsNothing);
    await tester.tap(find.text('Create a course'));
    await tester.pump();
    expect(find.text('Making courses is coming soon.'), findsOneWidget);
    await tester.scrollUntilVisible(find.byIcon(Icons.check_circle).first, 200, scrollable: find.byType(Scrollable).first);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  testWidgets('the locked Courses screen shows in Hindi on a small phone without overflowing', (tester) async {
    await openCourses(tester, bronze, hindi: true);
    expect(find.text('कोर्स बेचने के लिए प्लैटिनम तक पहुँचें'), findsOneWidget);
    expect(find.text('3,520 पॉइंट बाकी'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('आप क्या सिखा सकते हैं'), 200, scrollable: find.byType(Scrollable).first);
  });

  testWidgets('the Platinum studio shows in Hindi', (tester) async {
    await openCourses(tester, platinum, hindi: true);
    expect(find.text('आप कोर्स बेच सकते हैं'), findsOneWidget);
    expect(find.text('कोर्स बनाएँ'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    for (final (name, level) in [('locked', bronze), ('studio', platinum)]) {
      testWidgets('the $name Courses screen meets the guidelines in ${brightness.name} mode', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await openCourses(tester, level);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  }
}
