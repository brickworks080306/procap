import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/core/router.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  FilledButton mainButton(WidgetTester tester) => tester.widget<FilledButton>(find.byType(FilledButton));

  /// From the login screen: Create new account → Email → [email] → Get code.
  Future<void> signUpWithEmail(WidgetTester tester, String email) async {
    await tester.tap(find.text('Create new account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Email'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), email);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();
  }

  testWidgets('a signed-out person starts on the login screen, with a password or Google and no log-in by code', (
    tester,
  ) async {
    await pumpProCapApp(tester, auth: FakeAuthService());

    expect(find.text('Log in to ProCap'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.textContaining('code'), findsNothing, reason: 'codes are only for signing up and Forgot password');
    expect(find.byType(ProcapDock), findsNothing);
  });

  testWidgets('the old log-in-by-code address opens Home instead, not a code screen', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());

    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first)).read(routerProvider).go('/login/phone');
    await tester.pumpAndSettle();

    expect(find.text('Enter your mobile number'), findsNothing);
    expect(find.text('Log in to ProCap'), findsOneWidget, reason: 'signed out, Home sends them to log in');
  });

  testWidgets('a wrong email code shows what to do and keeps the person on the code screen', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());
    await signUpWithEmail(tester, 'asha@gmail.com');

    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();

    expect(find.text('That code is not right. Check it and try again.'), findsOneWidget);
    expect(find.text('Enter the code'), findsOneWidget);
    expect(mainButton(tester).onPressed, isNull, reason: 'the wrong code is cleared');
  });

  testWidgets('send again unlocks after 60 seconds and sends a new email code', (tester) async {
    final auth = (await pumpProCapApp(
      tester,
      auth: FakeAuthService(),
      profiles: FakeProfileRepository(profileExists: true),
    )).auth;
    await signUpWithEmail(tester, 'asha@gmail.com');

    expect(find.text('Send again in 60 seconds'), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));
    await tester.tap(find.text('Send the code again'));
    await tester.pumpAndSettle();

    expect(auth.emailCodesSentTo, ['asha@gmail.com', 'asha@gmail.com']);
    expect(find.text('New code sent'), findsOneWidget);
  });

  testWidgets('change email goes back to the sign-up screen', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());
    await signUpWithEmail(tester, 'asha@gmail.com');

    await tester.tap(find.text('Change email'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Get code'), findsOneWidget);
  });

  testWidgets('signing out from Profile returns to the login screen', (tester) async {
    await pumpProCapApp(tester);
    await tapInSettings(tester, 'Sign out');

    expect(find.text('Log in to ProCap'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('login and code screens meet touch-target, label and contrast guidelines in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester, auth: FakeAuthService());

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await signUpWithEmail(tester, 'asha@gmail.com');
      // Let the resend countdown end and the button finish fading to its enabled colours.
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
