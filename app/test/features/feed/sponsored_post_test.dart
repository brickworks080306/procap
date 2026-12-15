import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/feed/feed_controller.dart';
import 'package:procap/features/feed/feed_screen.dart';
import 'package:procap/features/feed/post.dart';

import '../../support/fake_feed_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Post companyPost({String id = 'ad'}) => Post(
        id: id,
        body: 'New launch in Vaishali Nagar',
        createdAt: DateTime.now(),
        authorId: 'b0000000-0000-0000-0000-000000000009',
        authorName: 'Staff member',
        companyId: 'c0000000-0000-0000-0000-000000000001',
        companyName: 'Shree Homes',
      );

  FakeFeedRepository feedWithAd({Post? sponsored}) => FakeFeedRepository(
        posts: [for (var i = 1; i <= 7; i++) samplePost(id: 'p$i', minutesAgo: i)],
      )..sponsored = (sponsored ?? companyPost()).asSponsored('boost-1');

  List<Post> homePosts(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(FeedScreen))).read(feedProvider(null)).value!.posts;

  testWidgets('a boosted post comes after the fifth post, shows its company and says Sponsored', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: feedWithAd());
    await openFeed(tester);

    expect([for (final post in homePosts(tester)) post.id], ['p1', 'p2', 'p3', 'p4', 'p5', 'ad', 'p6', 'p7']);
    await tester.scrollUntilVisible(find.text('Sponsored'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Shree Homes'), findsOneWidget);
    expect(find.text('Staff member'), findsNothing, reason: 'a company post shows the company, not the person who wrote it');
  });

  testWidgets('a post already in the page is not shown again as an ad', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: feedWithAd(sponsored: samplePost(id: 'p2')));
    await openFeed(tester);

    expect([for (final post in homePosts(tester)) post.id], ['p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7']);
    expect(homePosts(tester).every((post) => post.boostId == null), isTrue);
  });

  testWidgets('"I\'m interested" tells the company, and Undo takes it back', (tester) async {
    usePhoneScreen(tester);
    final feeds = feedWithAd();
    await pumpProCapApp(tester, feeds: feeds);
    await openFeed(tester);
    await tester.scrollUntilVisible(find.text("I'm interested"), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text("I'm interested"));
    await tester.pumpAndSettle();

    await tester.tap(find.text("I'm interested"));
    await tester.pumpAndSettle();
    expect(feeds.interestedBoostIds, {'boost-1'});
    expect(find.text('Sent to Shree Homes. They may contact you.'), findsOneWidget);
    expect(find.text('Interest sent'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(feeds.interestedBoostIds, isEmpty);
    expect(find.text("I'm interested"), findsOneWidget);
  });
}
