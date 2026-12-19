import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/features/auth/login_repository.dart';
import 'package:procap/features/auth/password_field.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_login_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Finder field(String label) => find.widgetWithText(TextField, label);
  FilledButton mainButton(WidgetTester tester) => tester.widget<FilledButton>(find.byType(FilledButton));

  Future<void> logIn(WidgetTester tester, String identifier, String password) async {
    await tester.enterText(field('Username, phone or email'), identifier);
    await tester.enterText(field('Password'), password);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
  }

  Future<void> openSignup(WidgetTester tester) async {
    await tester.tap(find.text('Create new account'));
    await tester.pumpAndSettle();
  }

  group('log in', () {
    testWidgets('a username and the right password open Home', (tester) async {
      final auth = (await pumpProCapApp(
        tester,
        auth: FakeAuthService(),
        profiles: FakeProfileRepository(profileExists: true),
      )).auth;

      await logIn(tester, 'asha.meena', FakeLoginRepository.password);

      expect(auth.passwordSignIns.single.email, 'asha.meena@accounts.test');
      expect(find.byType(ProcapDock), findsOneWidget);
    });

    testWidgets('a wrong password says so and stays on the login screen', (tester) async {
      final auth = (await pumpProCapApp(tester, auth: FakeAuthService())).auth;

      await logIn(tester, 'asha.meena', 'wrong one');

      expect(find.text('Wrong username or password. Check them and try again.'), findsOneWidget);
      expect(auth.passwordSignIns, isEmpty);
      expect(find.byType(ProcapDock), findsNothing);
    });

    testWidgets('too many tries asks the person to wait', (tester) async {
      final logins = FakeLoginRepository()..nextError = const LoginException('too_many_tries');
      await pumpProCapApp(tester, auth: FakeAuthService(), logins: logins);

      await logIn(tester, 'asha.meena', 'anything');

      expect(find.textContaining('Too many tries'), findsOneWidget);
    });

    testWidgets('Log in stays off until both boxes are filled, and the eye shows the password', (tester) async {
      await pumpProCapApp(tester, auth: FakeAuthService());

      expect(mainButton(tester).onPressed, isNull);
      await tester.enterText(field('Username, phone or email'), 'asha');
      await tester.pump();
      expect(mainButton(tester).onPressed, isNull);
      await tester.enterText(field('Password'), 'x');
      await tester.pump();
      expect(mainButton(tester).onPressed, isNotNull);

      TextField password() =>
          tester.widget<TextField>(find.descendant(of: find.byType(PasswordField), matching: find.byType(TextField)));
      expect(password().obscureText, isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(password().obscureText, isFalse);
    });
  });

  group('sign up', () {
    testWidgets('by phone: code, username and password make the account and sign in', (tester) async {
      final auth = FakeAuthService();
      final logins = FakeLoginRepository(auth: auth);
      await pumpProCapApp(tester, auth: auth, logins: logins, profiles: FakeProfileRepository(profileExists: true));
      await openSignup(tester);

      await tester.enterText(field('Mobile number'), '9876543210');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();
      expect(logins.signupCodesSentTo, ['+919876543210']);
      expect(find.text('Pick a username and password'), findsOneWidget);

      await tester.enterText(field('6-digit code'), FakeAuthService.correctCode);
      await tester.enterText(field('Username'), 'Ravi_Sharma');
      await tester.enterText(field('Password'), 'long enough');
      await tester.enterText(field('Confirm password'), 'long enough');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('Available'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();

      expect(logins.phoneAccounts.single, (phone: '+919876543210', username: 'ravi_sharma'));
      expect(auth.passwordSignIns.single.email, 'new-account@accounts.test');
      expect(find.byType(ProcapDock), findsOneWidget);
    });

    testWidgets('a taken username is flagged before saving', (tester) async {
      await pumpProCapApp(tester, auth: FakeAuthService());
      await openSignup(tester);
      await tester.enterText(field('Mobile number'), '9876543210');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();

      await tester.enterText(field('6-digit code'), FakeAuthService.correctCode);
      await tester.enterText(field('Username'), 'taken.name');
      await tester.enterText(field('Password'), 'long enough');
      await tester.enterText(field('Confirm password'), 'long enough');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('That username is taken. Try another.'), findsOneWidget);
      expect(mainButton(tester).onPressed, isNull);
    });

    testWidgets('a short password keeps Create account off', (tester) async {
      await pumpProCapApp(tester, auth: FakeAuthService());
      await openSignup(tester);
      await tester.enterText(field('Mobile number'), '9876543210');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();

      await tester.enterText(field('6-digit code'), FakeAuthService.correctCode);
      await tester.enterText(field('Username'), 'ravi');
      await tester.enterText(field('Password'), 'short');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(mainButton(tester).onPressed, isNull);
    });

    testWidgets('a number with 3 accounts says to use another number or email', (tester) async {
      final logins = FakeLoginRepository()..nextError = const LoginException('number_full');
      await pumpProCapApp(tester, auth: FakeAuthService(), logins: logins);
      await openSignup(tester);
      await tester.enterText(field('Mobile number'), '9876543210');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();

      expect(find.text('This number already has 3 accounts. Use another number or your email.'), findsOneWidget);
    });

    testWidgets('an SMS that could not be sent says to check the number', (tester) async {
      final logins = FakeLoginRepository()..nextError = const LoginException('sms_failed');
      await pumpProCapApp(tester, auth: FakeAuthService(), logins: logins);
      await openSignup(tester);
      await tester.enterText(field('Mobile number'), '9876543210');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();

      expect(find.text('We could not send the SMS. Check the number and try again.'), findsOneWidget);
    });

    testWidgets('by email: the code signs in, then a username and password are set', (tester) async {
      final auth = FakeAuthService();
      final logins = FakeLoginRepository(hasUsername: false, hasPassword: false, auth: auth);
      await pumpProCapApp(tester, auth: auth, logins: logins, profiles: FakeProfileRepository(profileExists: true));
      await openSignup(tester);

      await tester.tap(find.text('Email'));
      await tester.pumpAndSettle();
      expect(mainButton(tester).onPressed, isNull);
      await tester.enterText(field('Email'), 'Asha@Gmail.com ');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();
      expect(auth.emailCodesSentTo, ['asha@gmail.com']);

      await tester.enterText(find.byType(TextField), FakeAuthService.correctCode);
      await tester.pumpAndSettle();
      expect(find.text('Set your username and password'), findsOneWidget);
    });
  });

  testWidgets('an older account is asked once for a username and password, and can sign out instead', (tester) async {
    final logins = FakeLoginRepository(hasUsername: false, hasPassword: false);
    await pumpProCapApp(tester, logins: logins);

    expect(find.text('Set your username and password'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Log in to ProCap'), findsOneWidget);
  });

  testWidgets('Settings changes the password once the current one is right', (tester) async {
    final auth = (await pumpProCapApp(tester)).auth;
    await tapInSettings(tester, 'Password');

    await tester.enterText(field('Current password'), FakeLoginRepository.password);
    await tester.enterText(field('New password'), 'another long one');
    await tester.enterText(field('Confirm password'), 'another long one');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(auth.passwordsSet, ['another long one']);
    expect(find.text('Password changed'), findsOneWidget);
  });

  testWidgets('a wrong current password changes nothing and says what to do', (tester) async {
    final auth = (await pumpProCapApp(tester)).auth;
    await tapInSettings(tester, 'Password');

    await tester.enterText(field('New password'), 'another long one');
    await tester.enterText(field('Confirm password'), 'another long one');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull);

    await tester.enterText(field('Current password'), 'not my password');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(auth.passwordsSet, isEmpty);
    expect(find.textContaining("That isn't your current password"), findsOneWidget);
  });

  testWidgets('a forgotten current password is changed with a code and ends back in Settings', (tester) async {
    final logins = FakeLoginRepository();
    await pumpProCapApp(tester, logins: logins);
    await tapInSettings(tester, 'Password');

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Username, phone or email'), 'ravi.meena');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
    await tester.pumpAndSettle();
    await tester.enterText(field('6-digit code'), '123456');
    await tester.enterText(field('New password'), 'brand new one');
    await tester.enterText(field('Confirm password'), 'brand new one');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save new password'));
    await tester.pumpAndSettle();

    expect(logins.reset?.password, 'brand new one');
    expect(find.text('Password changed'), findsOneWidget);
    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('a confirmation that does not match says so and keeps Save off', (tester) async {
    final auth = (await pumpProCapApp(tester)).auth;
    await tapInSettings(tester, 'Password');
    await tester.enterText(field('Current password'), FakeLoginRepository.password);

    await tester.enterText(field('New password'), 'another long one');
    await tester.enterText(field('Confirm password'), 'another long on');
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull);
    expect(auth.passwordsSet, isEmpty);

    await tester.enterText(field('Confirm password'), 'another long one');
    await tester.pump();
    expect(find.text('Passwords do not match'), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNotNull);
  });

  testWidgets('Settings changes the username, and too soon a second time says when', (tester) async {
    final logins = FakeLoginRepository();
    await pumpProCapApp(tester, logins: logins);
    await tapInSettings(tester, 'Username');

    await tester.enterText(field('Username'), 'new.name');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    logins.nextError = const LoginException('username_too_soon');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('You can change your username once every 14 days.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(logins.username, 'new.name');
    expect(find.text('Username saved'), findsOneWidget);
  });

  test('usernames follow the server rule', () {
    for (final good in ['asha', 'asha.meena', 'ravi_99', 'Asha.Meena']) {
      expect(isGoodUsername(good), isTrue, reason: good);
    }
    for (final bad in ['as', '.asha', 'asha.', 'a..b', 'asha meena', 'x' * 31]) {
      expect(isGoodUsername(bad), isFalse, reason: bad);
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('login, sign-up and username screens meet the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      usePhoneScreen(tester);
      await pumpProCapApp(
        tester,
        auth: FakeAuthService(),
        logins: FakeLoginRepository(hasUsername: false, hasPassword: false),
      );

      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await check();
      await openSignup(tester);
      await check();
      await tester.enterText(field('Mobile number'), '9876543210');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();
      await check();
    });
  }
}
