import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/chat/chat_repository.dart';

import '../support/fake_chat_repository.dart';
import '../support/pump_app.dart';

/// The smiley in a text box puts emoji at the cursor, and the box acts as if they were typed.
void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';

  testWidgets('Emoji in the chat box inserts at the cursor, turns Voice into Send, and sends', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository(chats: [sampleChat()])
      ..infos['chat-with-$ravi'] = const ChatInfo(members: [me, ChatMember(id: ravi, name: 'Ravi Meena')]);
    await pumpProCapApp(tester, chats: chats);
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();

    final box = find.widgetWithText(TextField, 'Message');
    await tester.enterText(box, 'Nice plot');
    final field = tester.widget<TextField>(box);
    field.controller!.selection = const TextSelection.collapsed(offset: 4); // after "Nice"
    await tester.tap(find.byTooltip('Emoji'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('🏠'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    Navigator.of(tester.element(find.text('🏠'))).pop();
    await tester.pumpAndSettle();

    expect(field.controller!.text, 'Nice🏠 plot');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(chats.sent.single.body, 'Nice🏠 plot');
  });
}
