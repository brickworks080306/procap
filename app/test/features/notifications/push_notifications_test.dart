import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/feed/comments_screen.dart';
import 'package:procap/features/notifications/in_app_push.dart';
import 'package:procap/features/notifications/push_notifications.dart';

import '../../support/fake_feed_repository.dart';
import '../../support/fake_notifications_repository.dart';
import '../../support/fake_push_messaging.dart';
import '../../support/pump_app.dart';

void main() {
  testWidgets('once setup is done, push turns on and saves this phone\'s token for the person', (tester) async {
    usePhoneScreen(tester);
    final push = FakePushMessaging();
    await pumpProCapApp(tester, push: push);

    expect(push.enabled, 1);
    expect(push.savedTokens, ['fake-push-token-0123456789']);
  });

  testWidgets('when the person says no to notifications, nothing is saved and the app works as before', (tester) async {
    usePhoneScreen(tester);
    final push = FakePushMessaging(token: null);
    await pumpProCapApp(tester, push: push);

    expect(push.savedTokens, isEmpty);
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });

  testWidgets('tapping a push opens the screen it is about', (tester) async {
    usePhoneScreen(tester);
    final push = FakePushMessaging();
    await pumpProCapApp(tester, push: push, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));

    push.opened.add('/home/posts/p1/comments');
    await tester.pumpAndSettle();

    expect(find.byType(CommentsScreen), findsOneWidget);
  });

  testWidgets('a push that opened the app opens its screen', (tester) async {
    usePhoneScreen(tester);
    final push = FakePushMessaging(initial: '/home/posts/p1/comments');
    await pumpProCapApp(tester, push: push, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await tester.pumpAndSettle();

    expect(find.byType(CommentsScreen), findsOneWidget);
  });

  testWidgets('a push while the app is open drops in at the top, updates the bell, and opens its screen when tapped',
      (tester) async {
    usePhoneScreen(tester);
    final push = FakePushMessaging();
    final notifications = FakeNotificationsRepository();
    await pumpProCapApp(tester, push: push, notifications: notifications, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));

    notifications.notifications = [sampleNotification(1, 'post_commented', subjectId: 'p1')];
    push.arrived.add((title: 'ProCap', body: 'Navya commented: Nice plot', route: '/home/posts/p1/comments'));
    await tester.pumpAndSettle();
    expect(find.text('Navya commented: Nice plot'), findsOneWidget);
    expect(find.descendant(of: find.byTooltip('Notifications'), matching: find.text('1')), findsOneWidget);

    await tester.tap(find.text('Navya commented: Nice plot'));
    await tester.pumpAndSettle();
    expect(find.byType(CommentsScreen), findsOneWidget);
    expect(find.text('Navya commented: Nice plot'), findsNothing);
  });

  testWidgets('the banner goes away on its own, and is not shown on the screen it is about', (tester) async {
    usePhoneScreen(tester);
    final push = FakePushMessaging();
    await pumpProCapApp(tester, push: push, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));

    push.arrived.add((title: 'ProCap', body: 'Ravi liked your post', route: '/home/notifications'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Ravi liked your post'), findsOneWidget);
    await tester.pump(inAppPushShownFor);
    expect(find.text('Ravi liked your post'), findsNothing);

    push.opened.add('/home/posts/p1/comments');
    await tester.pumpAndSettle();
    push.arrived.add((title: 'ProCap', body: 'Navya commented: Nice plot', route: '/home/posts/p1/comments'));
    await tester.pumpAndSettle();
    expect(find.text('Navya commented: Nice plot'), findsNothing);
  });

  test('a push can only open screens inside the app', () {
    expect(isAppRoute('/chats/c1'), isTrue);
    expect(isAppRoute('//evil.example/page'), isFalse);
    expect(isAppRoute('https://evil.example'), isFalse);
  });

  testWidgets('signing out stops this phone\'s pushes', (tester) async {
    usePhoneScreen(tester);
    final push = FakePushMessaging();
    final app = await pumpProCapApp(tester, push: push);

    await app.auth.signOut();
    await tester.pumpAndSettle();

    expect(push.forgotten, 1);
  });

  testWidgets('chat pushes and the message text have their own switches', (tester) async {
    usePhoneScreen(tester);
    final notifications = FakeNotificationsRepository();
    await pumpProCapApp(tester, notifications: notifications);
    await tapInSettings(tester, 'Notifications');
    SwitchListTile preview() => tester.widget(find.widgetWithText(SwitchListTile, 'Show message text'));

    await tester.tap(find.text('Show message text'));
    await tester.pumpAndSettle();
    expect(notifications.savedSettings, {'message_preview': false});
    expect(find.text('Off: the lock screen says only “New message”'), findsOneWidget);

    await tester.tap(find.text('Chat messages'));
    await tester.pumpAndSettle();
    expect(notifications.savedSettings, {'message_preview': false, 'chat_message': false});
    expect(preview().onChanged, isNull, reason: 'without chat pushes there is no text to show or hide');
  });
}
