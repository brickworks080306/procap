import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_file_sharer.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> tapInProfile(WidgetTester tester, String text) async {
    await tapInSettings(tester, text);
  }

  testWidgets('deleting the account explains the 30 days, then signs out', (tester) async {
    usePhoneScreen(tester);
    final profiles = FakeProfileRepository(profileExists: true);
    final app = await pumpProCapApp(tester, profiles: profiles);

    await tapInProfile(tester, 'Delete my account');
    expect(find.textContaining('within 30 days'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete my account'));
    await tester.pumpAndSettle();

    expect(profiles.deletedAt, isNotNull);
    expect(app.auth.isSignedIn, isFalse);
    expect(find.text('Log in to ProCap'), findsOneWidget);
  });

  testWidgets('signing in to an account deleted less than 30 days ago offers to restore it', (tester) async {
    usePhoneScreen(tester);
    final profiles = FakeProfileRepository()..deletedAt = DateTime.now().subtract(const Duration(days: 3));
    await pumpProCapApp(tester, profiles: profiles);

    expect(find.text('You deleted your account'), findsOneWidget);
    await tester.tap(find.text('Restore my account'));
    await tester.pumpAndSettle();

    expect(profiles.deletedAt, isNull);
    expect(navButton('Home'), findsOneWidget);
  });

  testWidgets('Download my data shares everything as a JSON file', (tester) async {
    usePhoneScreen(tester);
    final sharer = FakeFileSharer();
    await pumpProCapApp(tester, fileSharer: sharer);

    await tapInProfile(tester, 'Download my data');

    final file = sharer.shared.single;
    expect((file.fileName, file.mimeType), ('procap-my-data.json', 'application/json'));
    expect(jsonDecode(utf8.decode(file.bytes)), {'profile': {'full_name': 'Asha Sharma'}});
  });

  for (final brightness in Brightness.values) {
    testWidgets('delete and restore screens meet the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester, profiles: FakeProfileRepository()..deletedAt = DateTime.now());
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
