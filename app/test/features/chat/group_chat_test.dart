import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/chat/chat_repository.dart';
import 'package:procap/features/chat/chat_screen.dart';
import 'package:procap/features/search/search_repository.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_connections_repository.dart';
import '../../support/fake_live_signals_repository.dart';
import '../../support/fake_search_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';
  const chatId = 'chat-with-$ravi';

  Finder tick(String label) => find.byWidgetPredicate((widget) => widget is Icon && widget.semanticLabel == label);

  Future<void> openChatTab(WidgetTester tester) async {
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();
  }

  testWidgets('my message gets two ticks when it reaches the other phone, and blue ticks when read', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository(chats: [sampleChat()])
      ..infos[chatId] = const ChatInfo(members: [me, ChatMember(id: ravi, name: 'Ravi Meena')])
      ..messages[chatId] = [sampleMessage(id: 'm1', body: 'Plot 42?', senderId: FakeAuthService.userId, minutesAgo: 1)];
    await pumpProCapApp(tester, chats: chats);
    await openChatTab(tester);
    expect(chats.markAllDeliveredCalls, greaterThan(0), reason: 'loading the chat list tells senders it arrived');
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
    expect(tick('Sent'), findsOneWidget);

    final receivedAt = DateTime.now().toUtc();
    chats.deliverReceipt(chatId, (userId: ravi, deliveredUpTo: receivedAt, readUpTo: null));
    await tester.pumpAndSettle();
    expect(tick('Delivered'), findsOneWidget);

    chats.deliverReceipt(chatId, (userId: ravi, deliveredUpTo: receivedAt, readUpTo: receivedAt));
    await tester.pumpAndSettle();
    expect(tick('Read'), findsOneWidget);
  });

  testWidgets('a new message puts a number on Messages and shows in the chat list at once', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository();
    final live = FakeLiveSignalsRepository();
    await pumpProCapApp(tester, chats: chats, liveSignals: live);
    Finder messages() => find.byTooltip('Messages');
    expect(find.descendant(of: messages(), matching: find.text('1')), findsNothing);

    chats
      ..unreadChats = 1
      ..chats.add(sampleChat());
    live.messageNew();
    await tester.pumpAndSettle();
    expect(find.descendant(of: messages(), matching: find.text('1')), findsOneWidget);

    await openChatTab(tester);
    chats.chats.insert(0, sampleChat(conversationId: 'chat-2', otherName: 'Neha Jain'));
    live.messageNew();
    await tester.pumpAndSettle();
    expect(find.text('Neha Jain'), findsOneWidget, reason: 'the open chat list refreshes too');
  });

  testWidgets('searching Messages also finds people by name, and tapping one opens a chat with them', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository(chats: [sampleChat()]);
    final search = FakeSearchRepository(hits: const [
      SearchHit(kind: SearchKind.person, id: 'n1', title: 'Navya Singh', detail: 'Broker, Vaishali Nagar'),
      SearchHit(kind: SearchKind.person, id: ravi, title: 'Ravi Meena'),
      SearchHit(kind: SearchKind.company, id: 'co1', title: 'Navya Homes'),
    ]);
    await pumpProCapApp(tester, chats: chats, search: search);
    await openChatTab(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Search people and chats'), 'Na');
    await tester.pumpAndSettle();
    expect(find.text('People'), findsNothing, reason: 'too short for a search');

    await tester.enterText(find.widgetWithText(TextField, 'Search people and chats'), 'navya');
    await tester.pumpAndSettle();
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Navya Singh'), findsOneWidget);
    expect(find.text('Navya Homes'), findsNothing, reason: 'only people can be messaged');

    await tester.tap(find.text('Navya Singh'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('a person already in a matching chat is not listed again under People', (tester) async {
    usePhoneScreen(tester);
    final search = FakeSearchRepository(hits: const [SearchHit(kind: SearchKind.person, id: ravi, title: 'Ravi Meena')]);
    await pumpProCapApp(tester, chats: FakeChatRepository(chats: [sampleChat()]), search: search);
    await openChatTab(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Search people and chats'), 'ravi');
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena'), findsOneWidget);
    expect(find.text('People'), findsNothing);
  });

  testWidgets('opening a chat marks its messages as read', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository(chats: [sampleChat()])
      ..infos[chatId] = const ChatInfo(members: [me, ChatMember(id: ravi, name: 'Ravi Meena')])
      ..messages[chatId] = [sampleMessage(id: 'm1', body: 'Hi')];
    await pumpProCapApp(tester, chats: chats);
    await openChatTab(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    expect(chats.seenMarks.where((mark) => mark.conversationId == chatId && mark.shown), isNotEmpty);
    expect(chats.seenMarks.last.upTo, chats.messages[chatId]!.first.createdAt);

    chats.reconnect(chatId);
    await tester.pumpAndSettle();
    expect(chats.seenMarks.where((mark) => mark.conversationId == chatId), hasLength(1),
        reason: 'catching up after a reconnect finds nothing new, so it does not mark again');
  });

  testWidgets('a new group from my connections opens its chat, where others\' messages show their names', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository();
    final connections = FakeConnectionsRepository(connections: [samplePerson(ravi, 'Ravi Meena'), samplePerson('n1', 'Neha Jain')]);
    await pumpProCapApp(tester, chats: chats, connections: connections);
    await openChatTab(tester);

    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Group name'), 'Jaipur plots team');
    await tester.tap(find.text('Ravi Meena'));
    await tester.pump();
    await tester.tap(find.text('Create group'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Jaipur plots team'), findsOneWidget);
    final groupId = chats.infos.keys.single;
    expect(chats.infos[groupId]!.members.map((member) => member.id), [FakeAuthService.userId, ravi]);

    chats.infos[groupId] = const ChatInfo(groupTitle: 'Jaipur plots team', members: [me, ChatMember(id: ravi, name: 'Ravi Meena')]);
    chats.deliverLive(sampleMessage(id: 'g1', conversationId: groupId, body: 'Site visit at 5'));
    await tester.pumpAndSettle();
    expect(find.text('Site visit at 5'), findsOneWidget);
  });

  testWidgets('Create group waits for a name and at least one person', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, connections: FakeConnectionsRepository(connections: [samplePerson(ravi, 'Ravi Meena')]));
    await openChatTab(tester);
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    FilledButton create() => tester.widget<FilledButton>(find.byWidgetPredicate((widget) => widget is FilledButton));

    expect(create().onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, 'Group name'), 'Team');
    await tester.pump();
    expect(create().onPressed, isNull, reason: 'nobody chosen yet');
    await tester.tap(find.text('Ravi Meena'));
    await tester.pump();
    expect(create().onPressed, isNotNull);
  });

  testWidgets('in group info an admin removes a member, and anyone can leave', (tester) async {
    usePhoneScreen(tester);
    const groupId = 'group-1';
    final chats = FakeChatRepository(chats: [sampleChat(conversationId: groupId)])
      ..infos[groupId] = const ChatInfo(groupTitle: 'Jaipur plots team', members: [
        ChatMember(id: FakeAuthService.userId, name: 'Asha Sharma', isAdmin: true),
        ChatMember(id: ravi, name: 'Ravi Meena'),
      ])
      ..messages[groupId] = [sampleMessage(id: 'g1', conversationId: groupId, body: 'Hello team')];
    await pumpProCapApp(tester, chats: chats);
    await openChatTab(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jaipur plots team'));
    await tester.pumpAndSettle();

    expect(find.text('Members · 2'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Members · 1'), findsOneWidget);

    await tester.tap(find.text('Leave group'));
    await tester.pumpAndSettle();
    expect(chats.infos[groupId]!.members, isEmpty);
    expect(find.text('New group'), findsOneWidget, reason: 'back on the Chat tab');
  });

  for (final brightness in Brightness.values) {
    testWidgets('new group screen meets the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester, connections: FakeConnectionsRepository(connections: [samplePerson(ravi, 'Ravi Meena')]));
      await openChatTab(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Group name'), 'Team');
      await tester.tap(find.text('Ravi Meena'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
