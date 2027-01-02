import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/core/view_tracker.dart';
import 'package:procap/features/consent/privacy_choices_screen.dart';
import 'package:procap/features/feed/post_card.dart';
import 'package:procap/features/insights/insights_repository.dart';
import 'package:procap/features/insights/light_trail_chart.dart';
import 'package:procap/features/insights/skyline_chart.dart';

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

    expect(find.text('38'), findsNWidgets(2), reason: 'the chosen figure is also the big one');
    expect(find.text('100% vs the 7 days before'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget, reason: 'visits doubled');
    expect(find.text('Up from 0'), findsOneWidget, reason: 'followers went from 0 to 4, which has no percentage');
    expect(find.text('210'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget, reason: 'post views fell from 500 to 400');
    expect(find.text('No change'), findsOneWidget, reason: 'likes, comments, shares held at 12');
  });

  testWidgets('the skyline follows the chosen tile, names its best day and tells the number of a touched day', (tester) async {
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

    expect(find.byType(SkylineChart), findsOneWidget);
    expect(find.text('Best day: 9'), findsOneWidget, reason: 'profile visits is the first tile');

    await tester.tap(find.text('People reached'));
    await tester.pumpAndSettle();
    expect(find.text('Best day: 90'), findsOneWidget, reason: 'the reach tile follows post views per day');

    await tester.tapAt(tester.getTopLeft(find.byType(SkylineChart)) + const Offset(10, 100));
    await tester.pumpAndSettle();
    expect(find.text('Dec 1: 90'), findsOneWidget, reason: 'the first tower is the first day');

    await tester.scrollUntilVisible(find.text('Jaipur · 12 people'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Jaipur · 12 people'), findsOneWidget);
    expect(find.text('Kota · 6 people'), findsOneWidget);
  });

  testWidgets('choosing 30 days asks for 30 days', (tester) async {
    final insights = await openInsights(tester, FakeInsightsRepository(summary: busyWeek));

    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();

    expect(insights.summaryDays, [7, 30]);
    expect(find.text('100% vs the 30 days before'), findsOneWidget);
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

  testWidgets('the month shows how people react, followers adding up, and the weekday most people look', (tester) async {
    // 30 November 2026 is a Monday; Sundays get the most views.
    final month = [
      for (var n = 0; n < 30; n++)
        InsightsDay(
          day: DateTime(2026, 11, 30 + n),
          profileVisits: 1,
          postViews: n % 7 == 6 ? 90 : 30,
          engagement: 4,
          followersNet: 2,
          likes: 3,
          comments: 1,
        ),
    ];
    await openInsights(tester, FakeInsightsRepository(summary: busyWeek, trendDays: month));

    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('How people react'), 200, scrollable: list);
    await tester.pumpAndSettle();
    expect(find.text('120'), findsOneWidget, reason: '90 likes and 30 comments');
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget, reason: 'nobody shared');
    await tester.scrollUntilVisible(find.text('New followers, adding up'), 200, scrollable: list);
    expect(find.text('60 so far'), findsOneWidget, reason: '2 more each day for 30 days');
    await tester.scrollUntilVisible(find.text('Most people see your posts on Sunday'), 200, scrollable: list);
    expect(find.text('90'), findsWidgets);
  });

  testWidgets('a week without reactions or followers says so and leaves out empty charts', (tester) async {
    await openInsights(
      tester,
      FakeInsightsRepository(
        summary: busyWeek,
        trendDays: [
          for (var n = 1; n <= 7; n++)
            InsightsDay(day: DateTime(2026, 12, n), profileVisits: 1, postViews: 5, engagement: 0, followersNet: 0),
        ],
      ),
    );
    await tester.scrollUntilVisible(find.text('Your best posts'), 200, scrollable: find.byType(Scrollable).first);

    expect(find.text('No likes, comments or shares in this time.'), findsOneWidget);
    expect(find.byType(LightTrailChart), findsNothing);
    expect(find.textContaining('Most people see your posts on'), findsNothing);
  });

  testWidgets('a post shows its views day by day, what people did, and the number of a touched day', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'mine', authorId: me, body: 'Plots near Ajmer Road')]),
      insights: FakeInsightsRepository(
        post: const PostInsights(views: 100, reached: 50, likes: 6, comments: 2, shares: 1, saves: 1, boostViews: 0, boostReached: 0),
        postDays: [
          PostDay(day: DateTime(2026, 12, 1), views: 70, reactions: 7),
          PostDay(day: DateTime(2026, 12, 2), views: 30, reactions: 2),
        ],
      ),
    );
    await openFeed(tester);
    await tester.tap(find.descendant(of: find.byType(PostCard), matching: find.text('Insights')));
    await tester.pumpAndSettle();

    expect(find.text('Seen by 50 people'), findsOneWidget);
    expect(find.text('Best day: 70'), findsOneWidget);
    await tester.tapAt(tester.getTopRight(find.byType(LightTrailChart).first) + const Offset(-4, 60));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2: 30'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget, reason: '6 likes of 10');
    expect(find.text('20 likes, comments, shares or saves for every 100 people who saw it'), findsOneWidget);
    expect(find.text('Likes, comments, shares per day'), findsOneWidget);
  });

  testWidgets('a post from today has no line yet', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'mine', authorId: me, body: 'Plots near Ajmer Road')]),
      insights: FakeInsightsRepository(postDays: [PostDay(day: DateTime(2026, 12, 1), views: 7, reactions: 1)]),
    );
    await openFeed(tester);
    await tester.tap(find.descendant(of: find.byType(PostCard), matching: find.text('Insights')));
    await tester.pumpAndSettle();

    expect(find.text('How people react'), findsOneWidget);
    expect(find.byType(LightTrailChart), findsNothing);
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
