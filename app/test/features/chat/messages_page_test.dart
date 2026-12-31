import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/theme/app_theme.dart';
import 'package:procap/features/chat/chat_summary.dart';
import 'package:procap/features/chat/message_bubble.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/pump_app.dart';

/// The Procap Messages page: unread count, search, All / Unread / Groups, and the chat's bubbles and day chips.
void main() {
  FakeChatRepository threeChats() => FakeChatRepository(chats: [
        sampleChat(conversationId: 'c1', otherName: 'Ravi Meena', preview: 'Is the plot free?', unread: true),
        sampleChat(conversationId: 'c2', otherName: 'Neha Jain', preview: 'Thanks', minutesAgo: 5),
        sampleChat(conversationId: 'c3', groupTitle: 'Jaipur brokers', preview: 'Meeting at 5', minutesAgo: 9),
      ])
        ..unreadChats = 1;

  Future<void> openMessages(WidgetTester tester, FakeChatRepository chats) async {
    await pumpProCapApp(tester, chats: chats);
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();
  }

  testWidgets('says how many chats are unread, and Unread and Groups narrow the list', (tester) async {
    await openMessages(tester, threeChats());
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('1 unread chat'), findsOneWidget);
    expect(find.text('Neha Jain'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Unread'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena'), findsOneWidget);
    expect(find.text('Neha Jain'), findsNothing);
    expect(find.text('Jaipur brokers'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Groups'));
    await tester.pumpAndSettle();
    expect(find.text('Jaipur brokers'), findsOneWidget);
    expect(find.text('Ravi Meena'), findsNothing);
  });

  testWidgets('search finds a chat by name, and says when nothing matches', (tester) async {
    await openMessages(tester, threeChats());

    await tester.enterText(find.widgetWithText(TextField, 'Search people and chats'), 'neha');
    await tester.pumpAndSettle();
    expect(find.text('Neha Jain'), findsOneWidget);
    expect(find.text('Ravi Meena'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Search people and chats'), 'zz');
    await tester.pumpAndSettle();
    expect(find.text('No chats match.'), findsOneWidget, reason: 'too short to search people, so only chats were searched');

    await tester.enterText(find.widgetWithText(TextField, 'Search people and chats'), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nothing found for “zzz”.'), findsOneWidget, reason: 'neither a chat nor a person matched');
  });

  testWidgets('with nothing unread, says all caught up', (tester) async {
    await openMessages(tester, FakeChatRepository(chats: [sampleChat()]));
    expect(find.text('All caught up'), findsOneWidget);
  });

  test('a chat list saved on the phone before the unread mark existed reads as read', () {
    final saved = sampleChat().toRow()..remove('unread');
    expect(ChatSummary.fromRow(saved).unread, isFalse);
    expect(ChatSummary.fromRow(sampleChat(unread: true).toRow()).unread, isTrue);
  });

  testWidgets('my messages are ice blue, the other person\'s are not, under a Today chip', (tester) async {
    final chats = FakeChatRepository(chats: [sampleChat()])
      ..messages['chat-with-b0000000-0000-0000-0000-000000000002'] = [
        sampleMessage(id: 'm2', body: 'Yes, it is', senderId: FakeAuthService.userId),
        sampleMessage(id: 'm1', body: 'Is the plot free?', minutesAgo: 1),
      ];
    await openMessages(tester, chats);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    Color? colourOf(String body) => (tester
            .widget<DecoratedBox>(find.descendant(of: find.widgetWithText(MessageBubble, body), matching: find.byType(DecoratedBox)).first)
            .decoration as BoxDecoration)
        .color;
    expect(colourOf('Yes, it is'), procapIce);
    expect(colourOf('Is the plot free?'), isNot(procapIce));
    expect(find.text('Today'), findsOneWidget, reason: 'one chip above the day\'s first message');
  });
}
