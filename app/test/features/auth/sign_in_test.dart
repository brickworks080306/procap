import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  FilledButton mainButton(WidgetTester tester) => tester.widget<FilledButton>(find.byType(FilledButton));

  /// From the login screen, opens Log in with a code instead.
  Future<void> openCodeLogin(WidgetTester tester) async {
    await tester.tap(find.text('Log in with a code instead'));
    await tester.pumpAndSettle();
  }

  Future<void> enterPhoneAndGetCode(WidgetTester tester, String phone) async {
    await tester.enterText(find.byType(TextField), phone);
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  testWidgets('a signed-out person starts on the login screen, with a code as another way in', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());

    expect(find.text('Log in to ProCap'), findsOneWidget);
    await openCodeLogin(tester);
    expect(find.text('Enter your mobile number'), findsOneWidget);
    expect(find.byType(ProcapDock), findsNothing);
  });

  testWidgets('Get code stays disabled until the number is a valid Indian mobile', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());
    await openCodeLogin(tester);

    expect(mainButton(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField), '5876543210');
    await tester.pump();
    expect(mainButton(tester).onPressed, isNull, reason: 'Indian mobiles start with 6 to 9');
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.pump();
    expect(mainButton(tester).onPressed, isNotNull);
  });

  testWidgets('a pasted or autofilled number with +91 keeps the right 10 digits', (tester) async {
    final auth = (await pumpProCapApp(
      tester,
      auth: FakeAuthService(),
      profiles: FakeProfileRepository(profileExists: true),
    )).auth;
    await openCodeLogin(tester);

    await tester.enterText(find.byType(TextField), '+91 98765 43210');
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '9876543210');

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(auth.codesSentTo, ['+919876543210']);
  });

  testWidgets('the right code signs the person in and opens Home', (tester) async {
    final auth = (await pumpProCapApp(
      tester,
      auth: FakeAuthService(),
      profiles: FakeProfileRepository(profileExists: true),
    )).auth;
    await openCodeLogin(tester);

    await enterPhoneAndGetCode(tester, '9876543210');
    expect(auth.codesSentTo, ['+919876543210']);
    expect(find.text('Sent by SMS to +91 98765 43210'), findsOneWidget);

    await tester.enterText(find.byType(TextField), FakeAuthService.correctCode);
    await tester.pumpAndSettle();

    expect(find.byType(ProcapDock), findsOneWidget);
    expect(find.text('Your story'), findsOneWidget, reason: 'the Feed tab opens first');
  });

  testWidgets('a wrong code shows what to do and keeps the person on the code screen', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());
    await openCodeLogin(tester);
    await enterPhoneAndGetCode(tester, '9876543210');

    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();

    expect(find.text('That code is not right. Check the SMS and try again.'), findsOneWidget);
    expect(find.text('Enter the code'), findsOneWidget);
    expect(find.byType(ProcapDock), findsNothing);
  });

  testWidgets('no internet shows a clear message on the phone screen', (tester) async {
    final auth = FakeAuthService()..sendCodeError = AuthRetryableFetchException(message: 'offline');
    await pumpProCapApp(tester, auth: auth);
    await openCodeLogin(tester);

    await enterPhoneAndGetCode(tester, '9876543210');

    expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
    expect(find.text('Enter your mobile number'), findsOneWidget);
  });

  testWidgets('send again unlocks after 60 seconds and sends a new code', (tester) async {
    final auth = (await pumpProCapApp(
      tester,
      auth: FakeAuthService(),
      profiles: FakeProfileRepository(profileExists: true),
    )).auth;
    await openCodeLogin(tester);
    await enterPhoneAndGetCode(tester, '9876543210');

    expect(find.text('Send again in 60 seconds'), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));
    await tester.tap(find.text('Send the code again'));
    await tester.pumpAndSettle();

    expect(auth.codesSentTo, ['+919876543210', '+919876543210']);
    expect(find.text('New code sent'), findsOneWidget);
  });

  testWidgets('change number goes back to the phone screen', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());
    await openCodeLogin(tester);
    await enterPhoneAndGetCode(tester, '9876543210');

    await tester.tap(find.text('Change number'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your mobile number'), findsOneWidget);
  });

  testWidgets('signing out from Profile returns to the login screen', (tester) async {
    await pumpProCapApp(tester);
    await tapInSettings(tester, 'Sign out');

    expect(find.text('Log in to ProCap'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('sign-in screens meet touch-target, label and contrast guidelines in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester, auth: FakeAuthService());
      await openCodeLogin(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      // Let the resend countdown end and the button finish fading to its enabled colours.
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
