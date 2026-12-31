import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/feed/comments_screen.dart';
import 'package:procap/features/notifications/app_notification.dart';
import 'package:procap/features/notifications/notifications_repository.dart';
import 'package:procap/features/notifications/notifications_screen.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_comments_repository.dart';
import '../../support/fake_connections_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_live_signals_repository.dart';
import '../../support/fake_notifications_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Finder bell() => find.byTooltip('Notifications');

  testWidgets('the bell shows how many are unread; opening the list clears it', (tester) async {
    usePhoneScreen(tester);
    final notifications = FakeNotificationsRepository(notifications: [
      sampleNotification(2, 'post_commented', subjectId: 'p1'),
      sampleNotification(1, 'connection_requested', actorName: 'Neha Jain', minutesAgo: 30),
    ]);
    await pumpProCapApp(tester, notifications: notifications);

    expect(find.descendant(of: bell(), matching: find.text('2')), findsOneWidget);
    await tester.tap(bell());
    await tester.pumpAndSettle();

    expect(find.text('Ravi Meena commented on your post'), findsOneWidget);
    expect(find.text('Neha Jain wants to connect with you'), findsOneWidget);
    expect(await notifications.unreadCount(), 0);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.descendant(of: bell(), matching: find.text('2')), findsNothing);
  });

  testWidgets('a new notification puts a number on the bell at once, without opening anything', (tester) async {
    usePhoneScreen(tester);
    final notifications = FakeNotificationsRepository();
    final live = FakeLiveSignalsRepository();
    await pumpProCapApp(tester, notifications: notifications, liveSignals: live);
    expect(live.listeners.keys, [FakeAuthService.userId], reason: 'the top bar listens on the reader\'s own channel');
    expect(find.descendant(of: bell(), matching: find.text('1')), findsNothing);

    notifications.notifications = [sampleNotification(1, 'post_commented', subjectId: 'p1')];
    live.notifyNew();
    await tester.pumpAndSettle();
    expect(find.descendant(of: bell(), matching: find.text('1')), findsOneWidget);
  });

  testWidgets('tapping a comment notification opens the post\'s comments', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]),
      notifications: FakeNotificationsRepository(notifications: [sampleNotification(1, 'post_commented', subjectId: 'p1')]),
    );
    await tester.tap(bell());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ravi Meena commented on your post'));
    await tester.pumpAndSettle();

    expect(find.byType(CommentsScreen), findsOneWidget);
  });

  testWidgets('a comment notification shows the comment, and its heart likes it right there', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository();
    await pumpProCapApp(
      tester,
      comments: comments,
      notifications: FakeNotificationsRepository(notifications: [
        sampleNotification(1, 'post_commented',
            subjectId: 'p1', comment: const NotifiedComment(id: 'c1', body: 'Is the plot still available?', likeCount: 0, likedByMe: false)),
      ]),
    );
    await tester.tap(bell());
    await tester.pumpAndSettle();

    expect(find.text('Is the plot still available?'), findsOneWidget);
    await tester.tap(find.byTooltip('Like'));
    await tester.pumpAndSettle();
    expect(comments.liked, {'c1'});
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('Reply answers a comment right from its notification, in the comment\'s thread', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository();
    await pumpProCapApp(
      tester,
      comments: comments,
      notifications: FakeNotificationsRepository(notifications: [
        sampleNotification(2, 'comment_replied', actorName: 'Neha Jain', subjectId: 'p1',
            comment: const NotifiedComment(id: 'r1', parentId: 'c0', body: 'Which sector?', likeCount: 0, likedByMe: false)),
        sampleNotification(1, 'post_commented',
            subjectId: 'p1', comment: const NotifiedComment(id: 'c1', body: 'Is the plot still available?', likeCount: 0, likedByMe: false)),
      ]),
    );
    await tester.tap(bell());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reply').last);
    await tester.pumpAndSettle();
    expect(find.text('Replying to Ravi Meena'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Yes, still available');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(comments.threads[(postId: 'p1', parentId: 'c1')]!.single.body, 'Yes, still available');
    expect(find.text('Reply sent'), findsOneWidget);

    await tester.tap(find.text('Reply').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sector 26');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(comments.threads[(postId: 'p1', parentId: 'c0')]!.single.body, 'Sector 26',
        reason: 'a reply to a reply joins the same thread, since replies are one level deep');
  });

  testWidgets('a reply that fails keeps the box open with what went wrong', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()..addError = Exception('offline');
    await pumpProCapApp(
      tester,
      comments: comments,
      notifications: FakeNotificationsRepository(notifications: [
        sampleNotification(1, 'post_commented',
            subjectId: 'p1', comment: const NotifiedComment(id: 'c1', body: 'Price?', likeCount: 0, likedByMe: false)),
      ]),
    );
    await tester.tap(bell());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Call me');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Replying to Ravi Meena'), findsOneWidget, reason: 'the box stays open');
    expect(find.text('Call me'), findsOneWidget, reason: 'what was typed is kept');
    expect(find.text('Reply sent'), findsNothing);
  });

  testWidgets('a like on my comment shows the comment, without a heart to like my own words', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      notifications: FakeNotificationsRepository(notifications: [
        sampleNotification(1, 'comment_liked',
            subjectId: 'p1', comment: const NotifiedComment(id: 'c1', body: 'Sector 26, near the park', likeCount: 1, likedByMe: false)),
      ]),
    );
    await tester.tap(bell());
    await tester.pumpAndSettle();

    expect(find.text('Ravi Meena liked your comment'), findsOneWidget);
    expect(find.text('Sector 26, near the park'), findsOneWidget);
    expect(find.byTooltip('Like'), findsNothing);
    expect(find.text('Reply'), findsNothing, reason: 'nothing to answer in a like on my own comment');
  });

  test('only the last 30 days are shown', () {
    final now = DateTime.utc(2026, 12, 16, 12);
    expect(notificationsSince(now), DateTime.utc(2026, 11, 16, 12));
  });

  testWidgets('the list shows 8, Show more brings the rest, and ones older than 30 days are left out', (tester) async {
    usePhoneScreen(tester);
    final day = 24 * 60;
    final notifications = FakeNotificationsRepository(notifications: [
      for (var i = 1; i <= 10; i++) sampleNotification(i, 'post_liked', actorName: 'Person $i', minutesAgo: i),
      sampleNotification(11, 'post_liked', actorName: 'Old Person', minutesAgo: 31 * day),
    ]);
    await pumpProCapApp(tester, notifications: notifications);
    await tester.tap(bell());
    await tester.pumpAndSettle();

    final list = find.descendant(of: find.byType(NotificationsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Show more').hitTestable(), 200, scrollable: list);
    expect(find.text('Person 8 liked your post'), findsOneWidget);
    expect(find.text('Person 9 liked your post'), findsNothing);

    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Person 10 liked your post').hitTestable(), 200, scrollable: list);
    expect(find.text('Show more'), findsNothing, reason: 'nothing more in the last 30 days');
    expect(find.text('Old Person liked your post'), findsNothing);
  });

  testWidgets('a private account always sees Follow requests at the top, with how many are waiting', (tester) async {
    usePhoneScreen(tester);
    const privateMe = Profile(id: FakeAuthService.userId, fullName: 'Asha Sharma', city: City.jaipur, privateAccount: true);
    final connections = FakeConnectionsRepository();
    await pumpProCapApp(
      tester,
      connections: connections,
      profiles: FakeProfileRepository(profileExists: true)..profiles[FakeAuthService.userId] = privateMe,
    );
    await tester.tap(bell());
    await tester.pumpAndSettle();
    expect(find.text('Follow requests'), findsOneWidget);
    expect(find.text('No follow requests'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    connections.followRequestList.addAll([
      samplePerson('b0000000-0000-0000-0000-000000000002', 'Ravi Meena'),
      samplePerson('b0000000-0000-0000-0000-000000000003', 'Neha Jain'),
    ]);
    await tester.tap(bell());
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena and 1 others'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('a public account has no Follow requests row', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester);
    await tester.tap(bell());
    await tester.pumpAndSettle();
    expect(find.text('Follow requests'), findsNothing);
  });

  testWidgets('with nothing new, the list says so', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester);
    await tester.tap(bell());
    await tester.pumpAndSettle();

    expect(find.text('No notifications yet.'), findsOneWidget);
  });

  testWidgets('a kind can be turned off in Profile → Notifications', (tester) async {
    usePhoneScreen(tester);
    final notifications = FakeNotificationsRepository();
    await pumpProCapApp(tester, notifications: notifications);
    await tapInSettings(tester, 'Notifications');

    await tester.tap(find.text('Likes on my posts'));
    await tester.pumpAndSettle();

    expect(notifications.savedSettings, {'post_liked': false});
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Likes on my posts')).value, isFalse);
  });

  for (final brightness in Brightness.values) {
    testWidgets('notifications meet the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(
        tester,
        notifications: FakeNotificationsRepository(notifications: [sampleNotification(1, 'post_liked', subjectId: 'p1')]),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.tap(bell());
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
