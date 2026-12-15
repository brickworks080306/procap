import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/core/view_tracker.dart';
import 'package:procap/features/consent/privacy_choices_screen.dart';
import 'package:procap/features/feed/post_card.dart';
import 'package:procap/features/insights/insights_charts.dart';
import 'package:procap/features/insights/insights_repository.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_insights_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const me = FakeAuthService.userId;
  const busyWeek = InsightsSummary(
    profileVisits: 38,
    previousProfileVisits: 19,
    postViews: 400,
    previousPostViews: 500,
    reached: 210,
    engagement: 12,
    previousEngagement: 12,
    followersNet: 4,
    previousFollowersNet: 0,
    namedVisitors: 1,
    privateVisitors: 3,
    showsNames: true,
  );

  Future<FakeInsightsRepository> openInsights(WidgetTester tester, FakeInsightsRepository insights) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, insights: insights);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    return insights;
  }

  testWidgets('the tiles show the week and how it compares with the week before', (tester) async {
    await openInsights(tester, FakeInsightsRepository(summary: busyWeek));

    expect(find.text('38'), findsOneWidget);
    expect(find.text('▲ 100% vs the 7 days before'), findsNWidgets(2), reason: 'visits doubled; followers went from 0 to 4');
    expect(find.text('210'), findsOneWidget);
    expect(find.text('▼ 20% vs the 7 days before'), findsOneWidget, reason: 'post views fell from 500 to 400');
    expect(find.text('Same as the 7 days before'), findsOneWidget, reason: 'likes, comments, shares held at 12');
  });

  testWidgets('the daily chart follows the chosen tile and names its best day; cities show as a ring', (tester) async {
    InsightsDay day(int visits, int views) =>
        InsightsDay(day: DateTime(2026, 12, 1), profileVisits: visits, postViews: views, engagement: 0, followersNet: 0);
    await openInsights(
      tester,
      FakeInsightsRepository(
        summary: busyWeek,
        trendDays: [day(2, 90), day(9, 40), day(5, 60)],
        groups: const [
          AudienceGroup(isCity: true, label: 'jaipur', people: 12),
          AudienceGroup(isCity: true, label: 'kota', people: 6),
          AudienceGroup(isCity: false, label: '2', people: 8),
        ],
      ),
    );

    expect(find.byType(TrendChart), findsOneWidget);
    expect(find.text('Best day: 9'), findsOneWidget, reason: 'profile visits is the first tile');

    await tester.tap(find.text('People reached'));
    await tester.pumpAndSettle();
    expect(find.text('Best day: 90'), findsOneWidget, reason: 'the reach tile follows post views per day');

    await tester.scrollUntilVisible(find.byType(DonutChart), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Jaipur · 12 people'), findsOneWidget);
    expect(find.text('Kota · 6 people'), findsOneWidget);
  });

  testWidgets('choosing 30 days asks for 30 days', (tester) async {
    final insights = await openInsights(tester, FakeInsightsRepository(summary: busyWeek));

    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();

    expect(insights.summaryDays, [7, 30]);
    expect(find.text('▲ 100% vs the 30 days before'), findsNWidgets(2));
  });

  testWidgets('reach says when it will be ready before the first hourly count', (tester) async {
    await openInsights(
      tester,
      FakeInsightsRepository(summary: InsightsSummary(
        profileVisits: 0, previousProfileVisits: 0, postViews: 0, previousPostViews: 0, reached: null, engagement: 0,
        previousEngagement: 0, followersNet: 0, previousFollowersNet: 0, namedVisitors: 0, privateVisitors: 0, showsNames: false,
      )),
    );

    expect(find.text('Ready within an hour'), findsOneWidget);
  });

  testWidgets('a person who shows their name sees named visitors and a count of the rest', (tester) async {
    final insights = FakeInsightsRepository(
      summary: busyWeek,
      visitorList: [ProfileVisitor(id: 'v1', fullName: 'Pooja Yadav', avatarPath: null, city: 'jaipur', visitedAt: DateTime(2026, 12, 14))],
    );
    await openInsights(tester, insights);
    await tester.scrollUntilVisible(find.text('Pooja Yadav'), 300, scrollable: find.byType(Scrollable).first);

    expect(find.text('Pooja Yadav'), findsOneWidget);
    expect(find.textContaining('Jaipur'), findsWidgets);
    expect(find.text('3 more people visited without showing their name'), findsOneWidget);
  });

  testWidgets('a person who hides their name sees only how many visited, and a way to show theirs', (tester) async {
    await openInsights(
      tester,
      FakeInsightsRepository(summary: InsightsSummary(
        profileVisits: 5, previousProfileVisits: 5, postViews: 0, previousPostViews: 0, reached: 0, engagement: 0,
        previousEngagement: 0, followersNet: 0, previousFollowersNet: 0, namedVisitors: 0, privateVisitors: 5, showsNames: false,
      )),
    );
    await tester.scrollUntilVisible(find.text('Show my name'), 300, scrollable: find.byType(Scrollable).first);

    expect(find.text('5 people visited your profile. Show your name when you visit to see who.'), findsOneWidget);
    await Scrollable.ensureVisible(tester.element(find.text('Show my name')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show my name'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Show my name when I visit profiles'), 300,
        scrollable: find.descendant(of: find.byType(PrivacyChoicesScreen), matching: find.byType(Scrollable)).first);
    expect(find.text('Show my name when I visit profiles'), findsOneWidget, reason: 'the privacy choices with the switch');
  });

  testWidgets('Insights under my own post shows its numbers, with the boost apart', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'mine', authorId: me, body: 'Plots near Ajmer Road')]),
      insights: FakeInsightsRepository(
        post: const PostInsights(views: 120, reached: 80, likes: 9, comments: 2, shares: 1, saves: 3, boostViews: 50, boostReached: 30),
      ),
    );
    await openFeed(tester);
    await tester.tap(find.descendant(of: find.byType(PostCard), matching: find.text('Insights')));
    await tester.pumpAndSettle();

    expect(find.text('Post insights'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.text('From your boost: 50 views, 30 people'), findsOneWidget);
  });

  testWidgets('no Insights under someone else\'s post', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: 'ravi')]));
    await openFeed(tester);

    expect(find.descendant(of: find.byType(PostCard), matching: find.text('Insights')), findsNothing);
  });

  testWidgets('a post that stayed on screen is counted for its owner', (tester) async {
    usePhoneScreen(tester);
    final insights = FakeInsightsRepository();
    await pumpProCapApp(
      tester,
      insights: insights,
      feeds: FakeFeedRepository(posts: [for (var i = 0; i < 25; i++) samplePost(id: 'p$i', minutesAgo: i)]),
    );
    await openFeed(tester);

    await tester.pump(viewDwell + const Duration(milliseconds: 100));
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();

    expect(insights.viewedPostIds, contains('p0'));
  });

  testWidgets('sharing a post is counted for its owner', (tester) async {
    usePhoneScreen(tester);
    final insights = FakeInsightsRepository();
    await pumpProCapApp(tester, insights: insights, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await openFeed(tester);

    await tester.tap(find.byTooltip('Share').first);
    await tester.pumpAndSettle();

    expect(insights.sharedPostIds, ['p1']);
  });

  testWidgets('opening someone\'s profile counts one visit for them', (tester) async {
    usePhoneScreen(tester);
    final insights = FakeInsightsRepository();
    await pumpProCapApp(tester, insights: insights);

    GoRouter.of(tester.element(find.byType(HomeShell))).push('/people/ravi');
    await tester.pumpAndSettle();

    expect(insights.visitedProfileIds, ['ravi']);
  });
}
