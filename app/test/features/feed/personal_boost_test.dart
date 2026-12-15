import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:procap/features/feed/boosts_repository.dart';
import 'package:procap/features/feed/post_card.dart';
import 'package:procap/features/levels/levels_repository.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_boosts_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_levels_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const me = FakeAuthService.userId;
  const silver = MyLevel(points: 700, level: 3, levelMin: 600, nextMin: 1500, streakDays: 0, longestDays: 0);
  const gold = MyLevel(points: 1600, level: 4, levelMin: 1500, nextMin: 4000, streakDays: 0, longestDays: 0);

  Future<FakeBoostsRepository> tapBoostOnOwnPost(WidgetTester tester, MyLevel level, {Object? sendError}) async {
    usePhoneScreen(tester);
    final boosts = FakeBoostsRepository(sendError: sendError);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'mine', authorId: me, minutesAgo: 5, body: 'Plots near Ajmer Road')]),
      levels: FakeLevelsRepository(level: level),
      boosts: boosts,
    );
    await tester.tap(find.descendant(
      of: find.ancestor(of: find.textContaining('Plots near'), matching: find.byType(PostCard)),
      matching: find.text('Boost post'),
    ));
    await tester.pumpAndSettle();
    return boosts;
  }

  testWidgets('below Gold, Boost post opens the Boost screen too: every level may boost', (tester) async {
    await tapBoostOnOwnPost(tester, silver);

    expect(find.textContaining('to unlock'), findsNothing);
    expect(find.text('Send for review'), findsOneWidget);
  });

  testWidgets('a Gold member boosts their post: choices, one button, sent for review', (tester) async {
    final boosts = await tapBoostOnOwnPost(tester, gold);

    expect(find.text('About 715 a day for 7 days'), findsOneWidget, reason: '₹500 (5,000 views) over 7 days is picked first');
    for (final choice in ['All cities', '14 days', '₹1,000']) {
      await tester.scrollUntilVisible(find.text(choice), 200, scrollable: find.byType(Scrollable).last);
      // Centred, so the button bar at the bottom does not cover it.
      await Scrollable.ensureVisible(tester.element(find.text(choice)), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
    }
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('10,000'), -200, scrollable: find.byType(Scrollable).last);
    expect(find.text('10,000'), findsOneWidget, reason: 'the big number counts up to the new total');
    expect(find.text('About 715 a day for 14 days'), findsOneWidget);
    await tester.tap(find.text('Send for review'));
    await tester.pumpAndSettle();

    final sent = boosts.sent.single;
    expect(sent.cities, isEmpty, reason: 'every city');
    expect((sent.postId, sent.days, sent.budgetPaise), ('mine', 14, 100000));
    expect(find.text('Sent for review'), findsOneWidget);
  });

  testWidgets('a post already being boosted gets no second boost, and the screen says where to look', (tester) async {
    await tapBoostOnOwnPost(tester, gold, sendError: const PostgrestException(message: 'duplicate key value', code: '23505'));
    await tester.tap(find.text('Send for review'));
    await tester.pumpAndSettle();

    expect(find.text('This post already has a boost waiting or running. See it in My boosts.'), findsOneWidget);
    expect(find.text('Send for review'), findsOneWidget, reason: 'the screen stays open');
  });

  testWidgets('My city is the default audience', (tester) async {
    final boosts = await tapBoostOnOwnPost(tester, gold);
    await tester.tap(find.text('Send for review'));
    await tester.pumpAndSettle();

    final sent = boosts.sent.single;
    expect(sent.cities, ['jaipur']);
    expect((sent.days, sent.budgetPaise), (7, 50000));
  });

  testWidgets('Boost post sits under your own posts only', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [
        samplePost(id: 'mine', authorId: me, minutesAgo: 5, body: 'Plots near Ajmer Road'),
        samplePost(id: 'theirs', minutesAgo: 10, body: 'Flats in Mansarovar'),
      ]),
    );
    Finder boostOn(String text) => find.descendant(
          of: find.ancestor(of: find.textContaining(text), matching: find.byType(PostCard)),
          matching: find.text('Boost post'),
        );

    expect(boostOn('Plots near'), findsOneWidget);
    expect(boostOn('Flats in'), findsNothing);
  });

  testWidgets("a person's boosted post says Sponsored and has no I'm interested", (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [for (var i = 1; i <= 6; i++) samplePost(id: 'p$i', minutesAgo: i)])
        ..sponsored = samplePost(id: 'theirs', authorName: 'Kiran Joshi', minutesAgo: 30).asSponsored('boost-2'),
    );
    await openFeed(tester);
    await tester.scrollUntilVisible(find.text('Sponsored'), 300, scrollable: find.byType(Scrollable).first);

    expect(find.text('Kiran Joshi'), findsOneWidget);
    expect(find.text("I'm interested"), findsNothing);
  });

  testWidgets('My boosts shows each boost and what it reached; Stop waits for Undo', (tester) async {
    usePhoneScreen(tester);
    final boosts = FakeBoostsRepository(mine: [
      MyBoost(
        id: 'b1',
        postBody: 'Plots near Ajmer Road',
        status: BoostStatus.approved,
        reviewNote: null,
        views: 1240,
        reach: 610,
        clicks: 32,
        spentPaise: 12400,
        budgetPaise: 50000,
        createdAt: DateTime(2026, 12, 11),
      ),
    ]);
    await pumpProCapApp(tester, boosts: boosts);
    await tapInSettings(tester, 'My boosts');

    expect(find.text('Running'), findsOneWidget);
    expect(find.text('1,240'), findsOneWidget);
    expect(find.text('Spent ₹124 of ₹500'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Stopped'), findsOneWidget);
    expect(boosts.stoppedIds, isEmpty, reason: 'sent only once the Undo bar closes');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Running'), findsOneWidget);
    expect(boosts.stoppedIds, isEmpty);
  });

  test('boosts run by the day in India, whatever the phone\'s time zone', () {
    expect(indiaToday(DateTime.utc(2026, 12, 11, 19, 0)), DateTime.utc(2026, 12, 12));
    expect(indiaToday(DateTime.utc(2026, 12, 11, 18, 0)), DateTime.utc(2026, 12, 11));
  });
}
