import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/feed/comments_screen.dart';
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
