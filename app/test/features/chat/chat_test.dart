import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:procap/features/chat/chat_cache.dart';
import 'package:procap/features/chat/chat_controller.dart';
import 'package:procap/features/chat/chat_message.dart';
import 'package:procap/features/chat/chat_repository.dart';
import 'package:procap/features/chat/chat_screen.dart';
import 'package:procap/features/moderation/report_reason.dart';
import 'package:procap/features/moderation/report_repository.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';
import 'package:procap/features/stories/story_preview.dart';
import 'package:procap/features/stories/story_viewer_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_report_repository.dart';
import '../../support/fake_stories_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';
  const chatId = 'chat-with-$ravi';

  Future<void> openChatTab(WidgetTester tester) async {
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();
  }

  Future<void> openChatWithRavi(WidgetTester tester) async {
    await openChatTab(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
  }

  Future<void> sendMessage(WidgetTester tester, String text) async {
    await tester.enterText(find.widgetWithText(TextField, 'Message'), text);
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
  }

  FakeChatRepository chatWithRavi({List<ChatMessage> messages = const []}) => FakeChatRepository(chats: [sampleChat()])
    ..infos[chatId] = const ChatInfo(members: [me, ChatMember(id: ravi, name: 'Ravi Meena')])
    ..messages[chatId] = [...messages];

  testWidgets('the Chat tab lists chats newest first, with the last message', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      chats: FakeChatRepository(chats: [
        sampleChat(conversationId: 'c1', otherName: 'Neha Jain', preview: 'See you at the site', mine: true),
        sampleChat(conversationId: 'c2', preview: 'Price?', minutesAgo: 90),
      ]),
    );
    await openFeed(tester);

    await openChatTab(tester);

    expect(find.text('You: See you at the site'), findsOneWidget);
    expect(find.text('Price?'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Neha Jain')).dy, lessThan(tester.getTopLeft(find.text('Ravi Meena')).dy));
  });

  testWidgets('with no chats, the Chat tab says how to start one', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester);
    await openFeed(tester);

    await openChatTab(tester);

    expect(find.text("No chats yet. Open someone's profile and tap Message."), findsOneWidget);
  });

  testWidgets('Message on someone\'s profile opens the chat, and a sent message shows with a tick', (tester) async {
    usePhoneScreen(tester);
    final profiles = FakeProfileRepository(profileExists: true);
    profiles.profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur);
    final chats = FakeChatRepository();
    await pumpProCapApp(tester, profiles: profiles, chats: chats, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await openFeed(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('No messages yet. Say hello!'), findsOneWidget);

    await sendMessage(tester, '  Is the plot available?  ');

    expect(chats.sent.single.body, 'Is the plot available?');
    expect(find.text('Is the plot available?'), findsOneWidget);
    expect(find.byIcon(Icons.done), findsOneWidget);
  });

  testWidgets('after the 5 free chats with people who are not friends, Message explains why it cannot open a 6th', (tester) async {
    usePhoneScreen(tester);
    final profiles = FakeProfileRepository(profileExists: true);
    profiles.profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur);
    final chats = FakeChatRepository()..startError = const PostgrestException(message: 'stranger_chat_limit', code: 'P0001');
    await pumpProCapApp(tester, profiles: profiles, chats: chats, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await openFeed(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsNothing);
    expect(find.text('You can start 5 chats with people who are not your friends. When you follow each other, you can chat freely.'), findsOneWidget);
  });

  group('a reply to a story', () {
    ChatMessage reply({int hoursAgo = 0}) => ChatMessage(
          id: 'r1',
          conversationId: chatId,
          senderId: ravi,
          body: 'Lovely flat!',
          storyId: 's1',
          createdAt: DateTime.now().toUtc().subtract(Duration(hours: hoursAgo)),
        );
    Finder preview() => find.descendant(of: find.byType(StoryPreview), matching: find.bySemanticsLabel('Your story'));

    Future<FakeStoriesRepository> openReply(WidgetTester tester, {Duration? storyLeft, int hoursAgo = 0}) async {
      usePhoneScreen(tester);
      final stories = FakeStoriesRepository();
      if (storyLeft != null) {
        stories.live['s1'] = (author: sampleStoryAuthor(FakeAuthService.userId, 'Me'), expiresAt: DateTime.now().add(storyLeft));
      }
      await pumpProCapApp(tester, chats: chatWithRavi(messages: [reply(hoursAgo: hoursAgo)]), stories: stories);
      await openFeed(tester);
      await openChatWithRavi(tester);
      expect(find.text('Replied to your story'), findsOneWidget);
      return stories;
    }

    testWidgets('shows the story while it is live, and a tap plays it', (tester) async {
      await openReply(tester, storyLeft: const Duration(hours: 2));
      expect(preview(), findsOneWidget);
      await tester.tap(preview());
      await tester.pumpAndSettle();
      expect(find.byType(StoryViewerScreen), findsOneWidget);
    });

    testWidgets('loses the picture the moment the story expires, and keeps the words', (tester) async {
      final stories = await openReply(tester, storyLeft: const Duration(minutes: 10));
      expect(preview(), findsOneWidget);
      stories.live.clear();
      await tester.pump(const Duration(minutes: 11));
      await tester.pumpAndSettle();
      expect(preview(), findsNothing);
      expect(find.text('Lovely flat!'), findsOneWidget);
    });

    testWidgets('shows no picture of a deleted story', (tester) async {
      await openReply(tester);
      expect(find.byType(StoryPreview), findsOneWidget);
      expect(preview(), findsNothing);
    });

    testWidgets('does not ask for the story of a reply over a day old', (tester) async {
      final stories = await openReply(tester, hoursAgo: 25);
      expect(stories.liveAsked, isEmpty);
    });
  });

  testWidgets('long-pressing someone else\'s message reports it; your own cannot be reported', (tester) async {
    usePhoneScreen(tester);
    final reports = FakeReportRepository();
    final chats = chatWithRavi(messages: [
      sampleMessage(id: 'm2', body: 'Mine', senderId: FakeAuthService.userId),
      sampleMessage(id: 'm1', body: 'Send the token money first', minutesAgo: 1),
    ]);
    await pumpProCapApp(tester, chats: chats, reports: reports);
    await openFeed(tester);
    await openChatWithRavi(tester);

    await tester.longPress(find.text('Mine'));
    await tester.pumpAndSettle();
    expect(find.text('Report message'), findsNothing);

    await tester.longPress(find.text('Send the token money first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fake or fraud'));
    await tester.pumpAndSettle();

    expect(reports.reports, [(ReportSubject.message, 'm1', ReportReason.scam)]);
  });

  testWidgets('your own profile has no Message button', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', authorId: FakeAuthService.userId, authorName: 'Asha Sharma')]));
    await openFeed(tester);

    await tester.tap(find.text('Asha Sharma'));
    await tester.pumpAndSettle();

    expect(find.text('Message'), findsNothing);
  });

  testWidgets('messages show newest at the bottom, and a new one from the other person appears live', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi(messages: [sampleMessage(id: 'm2', body: 'Yes, call me', minutesAgo: 1), sampleMessage(id: 'm1', body: 'Hi', minutesAgo: 5)]);
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);

    expect(tester.getTopLeft(find.text('Hi')).dy, lessThan(tester.getTopLeft(find.text('Yes, call me')).dy));
    chats.deliverLive(sampleMessage(id: 'm3', body: 'Are you coming?'));
    await tester.pumpAndSettle();

    expect(find.text('Are you coming?'), findsOneWidget);
  });

  testWidgets('a message that cannot be sent says so, and tapping it sends it again with the same id', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi()..sendError = AuthRetryableFetchException(message: 'offline');
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);

    await sendMessage(tester, 'Hello?');
    expect(find.text('Not sent. Tap to try again.'), findsOneWidget);

    chats.sendError = null;
    await tester.tap(find.text('Hello?'));
    await tester.pumpAndSettle();

    expect(find.text('Not sent. Tap to try again.'), findsNothing);
    expect(chats.sent.single.body, 'Hello?');
    expect(find.byIcon(Icons.done), findsOneWidget);
  });

  testWidgets('messages sent while offline arrive when the connection comes back', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi(messages: [sampleMessage(id: 'm1', body: 'Hi')]);
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);

    // Saved by the server while this phone was offline, so never delivered live.
    chats.messages[chatId]!.insert(0, sampleMessage(id: 'm2', body: 'I sent this while you were offline'));
    chats.reconnect(chatId);
    await tester.pumpAndSettle();

    expect(find.text('I sent this while you were offline'), findsOneWidget);
  });

  testWidgets('a chat opened before shows its messages at once, even offline', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi(messages: [sampleMessage(id: 'm1', body: 'Plot number 42')]);
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(chats.isListening(chatId), isFalse, reason: 'leaving the chat closes its live connection');

    chats.fetchError = AuthRetryableFetchException(message: 'offline');
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    expect(find.text('Plot number 42'), findsOneWidget);
  });

  testWidgets('after a long time offline, the newest messages show without a gap', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi(messages: [sampleMessage(id: 'old', body: 'Old message', minutesAgo: 600)]);
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();

    chats.messages[chatId] = [
      for (var i = 0; i < 60; i++) sampleMessage(id: 'new$i', body: 'New $i', minutesAgo: i),
      ...chats.messages[chatId]!,
    ];
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    expect(find.text('New 0'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(ChatScreen)));
    final shown = container.read(chatProvider(chatId)).value!.messages.map((message) => message.id);
    expect(shown, isNot(contains('old')), reason: '10 newer messages would be missing between it and the newest 50');
    expect(shown, hasLength(50));
  });

  testWidgets('a new message reusing an old message\'s id cannot hide the old one', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi(messages: [
      sampleMessage(id: 'm1', body: 'My price is 40 lakh', senderId: FakeAuthService.userId, minutesAgo: 2000),
    ]);
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);

    // More than a day later the server accepts the same id again (its key is id and time); the app must keep both.
    chats.deliverLive(sampleMessage(id: 'm1', body: 'Never mind'));
    await tester.pumpAndSettle();

    expect(find.text('My price is 40 lakh'), findsOneWidget);
    expect(find.text('Never mind'), findsOneWidget);
  });

  testWidgets('tapping the person at the top of a chat opens their profile', (tester) async {
    usePhoneScreen(tester);
    final profiles = FakeProfileRepository(profileExists: true);
    profiles.profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur, companyName: 'Shree Homes');
    await pumpProCapApp(tester, profiles: profiles, chats: chatWithRavi());
    await openFeed(tester);
    await openChatWithRavi(tester);

    await tester.tap(find.descendant(of: find.byType(AppBar), matching: find.text('Ravi Meena')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Jaipur · Shree Homes'), findsOneWidget);
  });

  testWidgets('while a chat cannot load, nothing can be typed into it (it would be lost)', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi();
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatTab(tester);
    chats.fetchError = AuthRetryableFetchException(message: 'offline');
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('a message that did not send is still there after leaving the chat and coming back', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi()..sendError = AuthRetryableFetchException(message: 'offline');
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);
    await sendMessage(tester, 'Call me at 5');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    expect(find.text('Call me at 5'), findsOneWidget);
    expect(find.text('Not sent. Tap to try again.'), findsOneWidget);
  });

  testWidgets('if the server saved a message but the answer was lost, it shows as sent, not failed', (tester) async {
    usePhoneScreen(tester);
    final chats = chatWithRavi();
    await pumpProCapApp(tester, chats: chats);
    await openFeed(tester);
    await openChatWithRavi(tester);
    chats.beforeSendFails = (message) => chats.deliverLive(message.withStatus(MessageStatus.sent));
    chats.sendError = AuthRetryableFetchException(message: 'connection dropped');

    await sendMessage(tester, 'See you there');

    expect(find.text('See you there'), findsOneWidget);
    expect(find.text('Not sent. Tap to try again.'), findsNothing);
  });

  test('one person\'s saved chats are deleted when someone else signs in on the phone', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    ChatCache(preferences, 'asha').saveMessages('c1', [sampleMessage(id: 'm1', body: 'Private')]);

    final ravisCache = ChatCache(preferences, 'ravi');

    expect(ravisCache.messages('c1'), isEmpty);
    expect(ChatCache(preferences, 'asha').messages('c1'), isEmpty, reason: 'deleted from the phone, not just hidden');
  });

  for (final brightness in Brightness.values) {
    testWidgets('chat screens meet the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final chats = chatWithRavi(messages: [sampleMessage(id: 'm1', body: 'Hi Asha')])..sendError = AuthRetryableFetchException(message: 'offline');
      await pumpProCapApp(tester, chats: chats);
      await openFeed(tester);
      await openChatTab(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Ravi Meena'));
      await tester.pumpAndSettle();
      await sendMessage(tester, 'Hello');
      await tester.enterText(find.widgetWithText(TextField, 'Message'), 'Typing');
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
