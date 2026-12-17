import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> continueWithGoogle(WidgetTester tester) async {
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
  }

  Future<void> enterPhoneAndGetCode(WidgetTester tester, String phone) async {
    await tester.enterText(find.byType(TextField), phone);
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  testWidgets('Google sign-in asks a new account for its phone number once, then opens Home', (tester) async {
    final auth = (await pumpProCapApp(tester, auth: FakeAuthService(), profiles: FakeProfileRepository(profileExists: true))).auth;

    await continueWithGoogle(tester);
    expect(auth.googleSignIns, 1);
    expect(find.text('Add your mobile number'), findsOneWidget);
    expect(find.byType(ProcapDock), findsNothing, reason: 'nothing else opens before the phone is confirmed');

    await enterPhoneAndGetCode(tester, '9876543210');
    expect(auth.phoneChecksSentTo, ['+919876543210']);
    expect(auth.codesSentTo, isEmpty, reason: 'the code confirms the number for this account, not a new sign-in');

    await tester.enterText(find.byType(TextField), FakeAuthService.correctCode);
    await tester.pumpAndSettle();

    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('a number that already has an account says how to connect Google instead', (tester) async {
    final auth = (await pumpProCapApp(tester, auth: FakeAuthService())).auth;
    await continueWithGoogle(tester);

    auth.phoneCheckError = const AuthApiException('Phone already registered', code: 'phone_exists');
    await enterPhoneAndGetCode(tester, '9876543210');

    expect(find.textContaining('This number already has a ProCap account'), findsOneWidget);
    expect(find.text('Add your mobile number'), findsOneWidget);
  });

  testWidgets('signing out from the phone step returns to the login screen', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());
    await continueWithGoogle(tester);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your mobile number'), findsOneWidget);
  });

  testWidgets('Settings connects Google to an account made with a phone number', (tester) async {
    final auth = (await pumpProCapApp(tester)).auth;
    await tapInSettings(tester, 'Connect Google');
    expect(auth.googleConnects, 1);
  });

  testWidgets('Settings shows when Google is already connected', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService(isSignedIn: true)..hasGoogle = true);
    await tapInSettings(tester, 'Google connected');
    expect(find.text('Connect Google'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the phone step meets touch-target, label and contrast guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester, auth: FakeAuthService());
      await continueWithGoogle(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
