import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/sharing/share_card.dart';
import 'package:procap/l10n/app_localizations.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../support/fake_file_sharer.dart';
import '../../support/fake_event_logger.dart';
import '../../support/pump_app.dart';

void main() {
  testWidgets('Share my profile shares a Story-sized card whose link and QR carry the person\'s invite code', (tester) async {
    usePhoneScreen(tester);
    final sharer = FakeFileSharer();
    final events = <Map<String, Object?>>[];
    await pumpProCapApp(tester, fileSharer: sharer, events: recordingEventLogger(events));
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share my profile'));
    await tester.pumpAndSettle();
    expect(find.text('Asha Sharma'), findsWidgets);
    expect(tester.widget<QrImageView>(find.byType(QrImageView)).semanticsLabel, 'https://procap.brickbytes.in/u/ab3cd4ef');

    // Drawing the image runs outside the test's fake clock and takes longer on a busy machine: wait for the share
    // itself (up to 10 seconds), not a fixed delay, which made this test fail now and then.
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      for (var tries = 0; sharer.shared.isEmpty && tries < 100; tries++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();

    expect(sharer.shared.single.text, 'See my ProCap profile: https://procap.brickbytes.in/u/ab3cd4ef');
    final image = await tester.runAsync(() => decodeImageFromList(sharer.shared.single.bytes));
    expect((image!.width, image.height), (1080, 1920));
    expect(events.single, containsPair('name', 'share'));
  });

  testWidgets('with no share sheet (a computer browser) the card downloads and the link is copied', (tester) async {
    usePhoneScreen(tester);
    final sharer = FakeFileSharer()..hasShareSheet = false;
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpProCapApp(tester, fileSharer: sharer);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Share my profile'));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      for (var tries = 0; copied == null && tries < 100; tries++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();

    expect(copied, 'https://procap.brickbytes.in/u/ab3cd4ef');
    expect(find.text('Link copied'), findsOneWidget);
  });

  testWidgets('a certificate card links to its check page, still carrying the invite code', (tester) async {
    final card = ShareCard.certificate(name: 'Asha Sharma', shareCode: 'ab3cd4ef', courseName: 'RERA basics', certificateId: 'C-123');
    expect(card.url, 'https://procap.brickbytes.in/c/C-123?ref=ab3cd4ef');

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: FittedBox(child: card)),
    ));
    expect(find.text('RERA basics'), findsOneWidget);
    expect(find.text('Earned a certificate in'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the share screen meets the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester);
      await tester.tap(navButton('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Share my profile'));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }
}
