import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/features/auth/login_repository.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_login_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> openForgotPassword(WidgetTester tester, {String typed = ''}) async {
    await tester.enterText(field('Username, phone or email'), typed);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
  }

  Future<void> enterCodeAndPassword(WidgetTester tester, String code) async {
    await tester.enterText(field('6-digit code'), code);
    await tester.enterText(field('New password'), 'brand new pass');
    await tester.enterText(field('Confirm password'), 'brand new pass');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save new password'));
    await tester.pumpAndSettle();
  }

  testWidgets('a code to the phone and a new password log the person straight in', (tester) async {
    final logins = FakeLoginRepository();
    final auth = (await pumpProCapApp(
      tester,
      auth: FakeAuthService(),
      logins: logins,
      profiles: FakeProfileRepository(profileExists: true),
    )).auth;

    await openForgotPassword(tester, typed: 'asha.meena');
    expect(find.widgetWithText(TextField, 'asha.meena'), findsOneWidget, reason: 'what was typed carries over');
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();

    expect(logins.resetCodesSentTo, ['asha.meena']);
    expect(find.text('We sent a code to the phone number on your account.'), findsOneWidget);
    await enterCodeAndPassword(tester, FakeAuthService.correctCode);

    expect(logins.reset?.password, 'brand new pass');
    expect(auth.passwordSignIns.single.password, 'brand new pass');
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('an email gets its code by email', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService());

    await openForgotPassword(tester, typed: 'asha@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();

    expect(find.text('We sent a code to the email on your account.'), findsOneWidget);
  });

  testWidgets('a wrong code says so and changes nothing', (tester) async {
    final logins = FakeLoginRepository();
    final auth = (await pumpProCapApp(tester, auth: FakeAuthService(), logins: logins)).auth;

    await openForgotPassword(tester, typed: 'asha.meena');
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();
    await enterCodeAndPassword(tester, '000000');

    expect(find.text('That code is not right. Check the SMS and try again.'), findsOneWidget);
    expect(logins.reset, isNull);
    expect(auth.passwordSignIns, isEmpty);
  });

  testWidgets('a number with several accounts asks which one, then resets that one', (tester) async {
    final logins = FakeLoginRepository()..accountsOnNumber = ['kiran.home', 'kiran.work'];
    await pumpProCapApp(
      tester,
      auth: FakeAuthService(),
      logins: logins,
      profiles: FakeProfileRepository(profileExists: true),
    );

    await openForgotPassword(tester, typed: '98333 00001');
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();
    await enterCodeAndPassword(tester, FakeAuthService.correctCode);

    expect(find.text('This number has more than one account. Which one?'), findsOneWidget);
    await tester.tap(find.text('@kiran.work'));
    await tester.pumpAndSettle();

    expect(logins.reset?.username, 'kiran.work');
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('the new password must be typed the same twice', (tester) async {
    final logins = FakeLoginRepository();
    await pumpProCapApp(tester, auth: FakeAuthService(), logins: logins);

    await openForgotPassword(tester, typed: 'asha.meena');
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();
    await tester.enterText(field('6-digit code'), FakeAuthService.correctCode);
    await tester.enterText(field('New password'), 'brand new pass');
    await tester.enterText(field('Confirm password'), 'brand new past');
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save new password')).onPressed, isNull);
    expect(logins.reset, isNull);
  });

  testWidgets('too many tries asks the person to wait', (tester) async {
    final logins = FakeLoginRepository()..nextError = const LoginException('too_many_tries');
    await pumpProCapApp(tester, auth: FakeAuthService(), logins: logins);

    await openForgotPassword(tester, typed: 'asha.meena');
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Too many tries'), findsOneWidget);
    expect(find.text('We sent a code to the phone number on your account.'), findsNothing);
  });
}
