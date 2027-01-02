import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/levels/badge_grid.dart';
import 'package:procap/features/levels/level_path.dart';
import 'package:procap/features/levels/level_strip.dart';
import 'package:procap/features/levels/levels_repository.dart';
import 'package:procap/features/sharing/share_card_screen.dart';

import '../../support/fake_levels_repository.dart';
import '../../support/pump_app.dart';

/// Badges on the Levels screen, and the celebration that appears wherever you are when one is new.
void main() {
  EarnedBadge badge(BadgeKind kind, {bool seen = false, int? number}) =>
      EarnedBadge(badge: kind, earnedAt: DateTime(2026, 12, 7), number: number, seen: seen);

  /// Lets the check that follows each move between screens run.
  Future<void> waitForCheck(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('a new level is celebrated once, only the highest of several, then each new badge', (tester) async {
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository(badges: [badge(BadgeKind.level2), badge(BadgeKind.level3), badge(BadgeKind.firstPost)]);
    await pumpProCapApp(tester, levels: levels);
    await waitForCheck(tester);

    expect(find.text('You reached Silver!'), findsOneWidget);
    expect(find.text('You reached Bronze!'), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('New badge!'), findsOneWidget);
    expect(find.text('First post'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(levels.earned.every((badge) => badge.seen), isTrue, reason: 'marked seen on the server');
    await tester.tap(navButton('Profile'));
    await waitForCheck(tester);
    expect(find.text('New badge!'), findsNothing, reason: 'not shown twice');
  });

  testWidgets('every badge and level has its medal picture', (tester) async {
    final medals = [
      for (final kind in BadgeKind.values) BadgeMedal(kind: kind),
      for (var level = 1; level <= levelStarts.length; level++) ...[LevelBadge(level: level), LevelBadge(level: level, size: 72)],
    ];
    for (final (index, medal) in medals.indexed) {
      await tester.pumpWidget(MaterialApp(home: KeyedSubtree(key: ValueKey(index), child: medal)));
      final picture = tester.widget<Image>(find.byType(Image)).image;
      await tester.runAsync(() => precacheImage(picture, tester.element(find.byType(Image))));
      expect(tester.takeException(), isNull, reason: '$picture');
    }
  });

  testWidgets('badges already celebrated are not shown again', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, levels: FakeLevelsRepository(badges: [badge(BadgeKind.level2, seen: true)]));
    await waitForCheck(tester);
    expect(find.textContaining('You reached'), findsNothing);
  });

  testWidgets('Share on the celebration opens the card for WhatsApp Status', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, levels: FakeLevelsRepository(badges: [badge(BadgeKind.foundingMember, number: 12)]));
    await waitForCheck(tester);

    expect(find.text('Founding Member'), findsOneWidget);
    expect(find.text('No. 12'), findsOneWidget);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardScreen), findsOneWidget);
  });

  testWidgets('the Levels screen shows earned badges and how to earn the rest', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, levels: FakeLevelsRepository(badges: [badge(BadgeKind.foundingMember, number: 7, seen: true)]));
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Level 1 · Naya Saathi'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Clear 10 game levels'), 300, scrollable: find.byType(Scrollable).first);

    expect(find.text('No. 7'), findsOneWidget);
    expect(find.text('Share your first post'), findsOneWidget);
    expect(find.text('Not earned yet'), findsNWidgets(5));
  });
}
