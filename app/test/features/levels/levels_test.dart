import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/levels/levels_repository.dart';
import 'package:procap/features/levels/points_history_screen.dart';

import '../../support/fake_levels_repository.dart';
import '../../support/pump_app.dart';

/// Your level on your profile, and the Levels screen it opens: standing, ladder, how to earn, and paged history.
void main() {
  const bronze = MyLevel(points: 480, level: 2, levelMin: 200, nextMin: 600, streakDays: 3, longestDays: 9);

  PointEvent event(int index, {PointSource source = PointSource.post, int points = 5}) =>
      PointEvent(id: 'e$index', source: source, points: points, createdAt: DateTime(2026, 12, 7, 10).subtract(Duration(minutes: index)));

  Future<FakeLevelsRepository> openProfile(WidgetTester tester, {MyLevel level = bronze, List<PointEvent>? events}) async {
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository(level: level, events: events);
    await pumpProCapApp(tester, levels: levels);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    return levels;
  }

  Future<void> openLevels(WidgetTester tester) async {
    await tester.tap(find.text('Level 2 · Bronze'));
    await tester.pumpAndSettle();
  }

  testWidgets('the profile shows the level, the way to the next one and the streak', (tester) async {
    await openProfile(tester);

    expect(find.text('Level 2 · Bronze'), findsOneWidget);
    expect(find.text('120 points to Silver'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('3-day streak')), findsOneWidget);
  });

  testWidgets('Levels shows where you stand, the six levels and how to earn', (tester) async {
    await openProfile(tester);
    await openLevels(tester);

    expect(find.text('480 points'), findsOneWidget);
    expect(find.text('Longest: 9 days'), findsOneWidget);
    expect(find.text('4 more days to the +50 bonus'), findsOneWidget, reason: 'day 3 of the week towards the 7th-day bonus');
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('You are here'), 200, scrollable: list);
    for (final name in ['Naya Saathi', 'Silver', 'Gold', 'Platinum', 'Diamond']) {
      await tester.scrollUntilVisible(find.text(name), 200, scrollable: list);
    }
    await tester.scrollUntilVisible(find.text('Clear a game level: +10'), 200, scrollable: list);
    expect(find.text('Post something: +5, up to 3 a day'), findsOneWidget);
  });

  testWidgets('Levels shows the latest five points; See all lists every award and reversal, loading more as it scrolls', (tester) async {
    await openProfile(tester, events: [
      event(0, source: PointSource.postRemoved, points: -7),
      event(1, source: PointSource.streakWeek, points: 50),
      for (var index = 2; index < 24; index++) event(index),
      event(24, source: PointSource.gameLevel, points: 10),
    ]);
    await openLevels(tester);

    await tester.scrollUntilVisible(find.text('See all points'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('-7'), findsOneWidget);
    expect(find.text('Post removed'), findsOneWidget);
    expect(find.text('7-day streak bonus'), findsOneWidget);
    expect(find.byType(PointsHistoryRow), findsNWidgets(5));

    await Scrollable.ensureVisible(tester.element(find.text('See all points')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all points'));
    await tester.pumpAndSettle();
    expect(find.byType(PointsHistoryScreen), findsOneWidget, reason: 'the full list opens on its own screen');
    await tester.scrollUntilVisible(find.text('Game level cleared'), 400, scrollable: find.byType(Scrollable).last);
    expect(find.text('+10'), findsOneWidget, reason: 'the 25th row is on the second page');
  });

  testWidgets('a new person starts at level 1 with no points and no streak', (tester) async {
    await openProfile(tester, level: const MyLevel(points: 0, level: 1, levelMin: 0, nextMin: 200, streakDays: 0, longestDays: 0));
    expect(find.text('200 points to Bronze'), findsOneWidget);
    await tester.tap(find.text('Level 1 · Naya Saathi'));
    await tester.pumpAndSettle();

    expect(find.text('Post or play today to start a streak'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('No points yet'), 300, scrollable: find.byType(Scrollable).first);
  });

  testWidgets('at the top level there is nothing left to reach', (tester) async {
    await openProfile(tester, level: const MyLevel(points: 12000, level: 6, levelMin: 10000, streakDays: 0, longestDays: 0));
    expect(find.text('You have reached the top level'), findsOneWidget);
  });

  testWidgets('when points cannot load, the profile says so and offers Try again', (tester) async {
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository()..error = Exception('offline');
    await pumpProCapApp(tester, levels: levels);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();

    levels.error = null;
    await tester.tap(find.textContaining('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Level 1 · Naya Saathi'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the colourful Levels screen keeps its text readable in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await openProfile(tester, events: [event(0), event(1, source: PointSource.postRemoved, points: -5)]);
      await expectLater(tester, meetsGuideline(textContrastGuideline), reason: 'the navy level card on the profile');
      await openLevels(tester);

      final list = find.byType(Scrollable).first;
      await expectLater(tester, meetsGuideline(textContrastGuideline), reason: 'where you stand');
      await tester.scrollUntilVisible(find.text('All levels'), 300, scrollable: list);
      await expectLater(tester, meetsGuideline(textContrastGuideline), reason: 'the road');
      await tester.scrollUntilVisible(find.text('-5'), 300, scrollable: list);
      await expectLater(tester, meetsGuideline(textContrastGuideline), reason: 'badges, how to earn and history pills');
    });
  }
}
