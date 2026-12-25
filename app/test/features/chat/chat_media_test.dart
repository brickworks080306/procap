import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:procap/features/chat/chat_media.dart';
import 'package:procap/features/chat/chat_message.dart';
import 'package:procap/features/chat/chat_repository.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_image_picker.dart';
import '../../support/fake_voice_recorder.dart';
import '../../support/pump_app.dart';

void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';
  const chatId = 'chat-with-$ravi';
  final realPicker = ImagePickerPlatform.instance;
  setUp(() => ImagePickerPlatform.instance = FakeImagePicker(photo: samplePhoto));
  tearDown(() => ImagePickerPlatform.instance = realPicker);

  FakeChatRepository chatWithRavi({List<ChatMessage> messages = const []}) => FakeChatRepository(chats: [sampleChat()])
    ..infos[chatId] = const ChatInfo(members: [me, ChatMember(id: ravi, name: 'Ravi Meena')])
    ..messages[chatId] = [...messages];

  Future<void> openChat(WidgetTester tester, FakeChatRepository chats, {FakeVoiceRecorder? recorder}) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, chats: chats, voiceRecorder: recorder);
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
  }

  Finder voiceButton() => find.bySemanticsLabel('Voice');

  testWidgets('Photo sends a photo from the gallery, shown at once in the chat', (tester) async {
    final chats = chatWithRavi();
    await openChat(tester, chats);

    await tester.tap(find.byTooltip('Photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload from gallery'));
    await tester.pumpAndSettle();

    expect(chats.sent.single.kind, MessageKind.photo);
    expect(chats.sent.single.mediaPath, '$chatId/${chats.sent.single.id}.jpg');
    expect(find.byType(ChatPhoto), findsOneWidget);
  });

  testWidgets('holding Voice records a voice note; letting go sends it with its length', (tester) async {
    final chats = chatWithRavi();
    await openChat(tester, chats, recorder: FakeVoiceRecorder(length: const Duration(seconds: 4)));

    await tester.longPress(voiceButton());
    await tester.pumpAndSettle();

    expect(chats.sent.single.kind, MessageKind.voice);
    expect(chats.sent.single.mediaDurationMs, 4000);
    expect(find.byType(VoiceNotePlayer), findsOneWidget);
    expect(find.text('0:04'), findsOneWidget);
  });

  testWidgets('a quick tap on Voice explains to hold it, and sends nothing', (tester) async {
    final chats = chatWithRavi();
    await openChat(tester, chats);

    await tester.tap(voiceButton());
    await tester.pumpAndSettle();

    expect(find.text('Hold the Voice button while you speak, then let go to send.'), findsOneWidget);
    expect(chats.sent, isEmpty);
  });

  testWidgets('a recording shorter than a second is not sent', (tester) async {
    final chats = chatWithRavi();
    await openChat(tester, chats, recorder: FakeVoiceRecorder(length: const Duration(milliseconds: 400)));

    await tester.longPress(voiceButton());
    await tester.pumpAndSettle();

    expect(chats.sent, isEmpty);
    expect(find.text('Hold the Voice button while you speak, then let go to send.'), findsOneWidget);
  });

  testWidgets('without the microphone allowed, Voice says how to allow it', (tester) async {
    final chats = chatWithRavi();
    await openChat(tester, chats, recorder: FakeVoiceRecorder(allowed: false));

    await tester.longPress(voiceButton());
    await tester.pumpAndSettle();

    expect(find.text("Allow the microphone in your phone's settings to send voice messages."), findsOneWidget);
    expect(chats.sent, isEmpty);
  });

  testWidgets('letting go of Voice while the microphone is still starting records and sends nothing', (tester) async {
    final chats = chatWithRavi();
    final recorder = FakeVoiceRecorder()..starting = Completer<void>();
    await openChat(tester, chats, recorder: recorder);

    final press = await tester.startGesture(tester.getCenter(voiceButton()));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await press.up();
    recorder.starting!.complete();
    await tester.pumpAndSettle();

    expect(recorder.recording, isFalse);
    expect(recorder.cancels, 1);
    expect(chats.sent, isEmpty);
  });

  testWidgets('the first press, when the phone asks for the microphone, records nothing and says to press again', (tester) async {
    final chats = chatWithRavi();
    await openChat(tester, chats, recorder: FakeVoiceRecorder(askedNow: true));

    await tester.longPress(voiceButton());
    await tester.pumpAndSettle();

    expect(chats.sent, isEmpty);
    expect(find.text('Hold the Voice button while you speak, then let go to send.'), findsOneWidget);
  });

  testWidgets('a call interrupting a recording throws it away', (tester) async {
    final chats = chatWithRavi();
    final recorder = FakeVoiceRecorder();
    await openChat(tester, chats, recorder: recorder);

    final press = await tester.startGesture(tester.getCenter(voiceButton()));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await tester.pump();
    expect(recorder.recording, isTrue);
    await press.cancel();
    await tester.pumpAndSettle();

    expect(recorder.recording, isFalse);
    expect(chats.sent, isEmpty);
  });

  testWidgets('typing turns Voice into Send', (tester) async {
    await openChat(tester, chatWithRavi());

    expect(voiceButton(), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Message'), 'Hi');
    await tester.pump();

    expect(voiceButton(), findsNothing);
    expect(find.text('Send'), findsOneWidget);
  });

  testWidgets('the chat list says Photo or Voice message for those messages', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      chats: FakeChatRepository(chats: [
        sampleChat(conversationId: 'c1', otherName: 'Ravi Meena', preview: '', kind: MessageKind.photo),
        sampleChat(conversationId: 'c2', otherName: 'Neha Jain', preview: '', kind: MessageKind.voice, mine: true, minutesAgo: 5),
      ]),
    );
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();

    expect(find.text('📷 Photo'), findsOneWidget);
    expect(find.text('You: 🎤 Voice message'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('chat with photos and voice notes meets the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final chats = chatWithRavi(messages: [
        ChatMessage(
          id: 'v1',
          conversationId: chatId,
          senderId: FakeAuthService.userId,
          createdAt: DateTime.now().toUtc(),
          kind: MessageKind.voice,
          mediaPath: '$chatId/v1.m4a',
          mediaDurationMs: 7000,
        ),
      ]);
      await openChat(tester, chats);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
