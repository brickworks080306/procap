import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/features/auth/email_accounts_repository.dart';
import 'package:procap/features/auth/login_repository.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_email_accounts_repository.dart';
import '../../support/fake_login_repository.dart';
import '../../support/pump_app.dart';

const _me = EmailAccount(userId: FakeAuthService.userId, fullName: 'Asha Meena', username: 'asha');
const _other = EmailAccount(userId: 'a0000000-0000-0000-0000-000000000002', fullName: 'Asha Homes', username: 'ashahomes');

void main() {
  Future<void> continueWithGoogle(WidgetTester tester) async {
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
  }

  testWidgets('a Gmail with several accounts asks which to open, and opens the one picked', (tester) async {
    final emails = FakeEmailAccountsRepository(accounts: [_me, _other]);
    await pumpProCapApp(tester, auth: FakeAuthService(), emailAccounts: emails);

    await continueWithGoogle(tester);
    expect(find.text('Which account?'), findsOneWidget);
    expect(find.text('@asha'), findsOneWidget);
    expect(find.byType(ProcapDock), findsNothing, reason: 'nothing opens before an account is picked');

    await tester.tap(find.text('@ashahomes'));
    await tester.pumpAndSettle();
    expect(emails.opened, [_other.userId]);
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('picking the account just signed in opens it without switching', (tester) async {
    final emails = FakeEmailAccountsRepository(accounts: [_me, _other]);
    await pumpProCapApp(tester, auth: FakeAuthService(), emailAccounts: emails);

    await continueWithGoogle(tester);
    await tester.tap(find.text('@asha'));
    await tester.pumpAndSettle();
    expect(emails.opened, isEmpty);
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('a Gmail with one account opens it straight away', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService(), emailAccounts: FakeEmailAccountsRepository(accounts: [_me]));

    await continueWithGoogle(tester);
    expect(find.text('Which account?'), findsNothing);
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('a Gmail new to ProCap may still make its own account', (tester) async {
    final auth = FakeAuthService();
    await pumpProCapApp(
      tester,
      auth: auth,
      logins: FakeLoginRepository(hasUsername: false, hasPassword: false, auth: auth),
      emailAccounts: FakeEmailAccountsRepository(accounts: [_other]),
    );

    await continueWithGoogle(tester);
    await tester.tap(find.text('Make a new account'));
    await tester.pumpAndSettle();
    expect(find.text('Set your username and password'), findsOneWidget);
  });

  testWidgets('a failed switch says what to do and stays on the list', (tester) async {
    final emails = FakeEmailAccountsRepository(accounts: [_me, _other]);
    await pumpProCapApp(tester, auth: FakeAuthService(), emailAccounts: emails);
    await continueWithGoogle(tester);

    emails.nextError = const LoginException('sign_in_again');
    await tester.tap(find.text('@ashahomes'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in again to open this account.'), findsOneWidget);
    expect(find.text('Which account?'), findsOneWidget);
  });

  testWidgets('a password log-in never asks which account', (tester) async {
    await pumpProCapApp(tester, emailAccounts: FakeEmailAccountsRepository(accounts: [_me, _other]));
    expect(find.text('Which account?'), findsNothing);
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  group('Settings → Email', () {
    Future<void> sendCodeTo(WidgetTester tester, String email) async {
      await tapInSettings(tester, 'Email');
      expect(find.text('Add your Gmail'), findsWidgets);
      await tester.enterText(find.widgetWithText(TextField, 'Email'), email);
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Get code'));
      await tester.pumpAndSettle();
    }

    testWidgets('adds a Gmail with the code sent to it', (tester) async {
      final emails = FakeEmailAccountsRepository();
      await pumpProCapApp(tester, emailAccounts: emails);
      await sendCodeTo(tester, 'asha@gmail.com');
      expect(emails.codesSentTo, ['asha@gmail.com']);
      expect(find.text('We sent a code to asha@gmail.com.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, '6-digit code'), '000000');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Gmail'));
      await tester.pumpAndSettle();
      expect(find.text('That code is not right. Check the SMS and try again.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, '6-digit code'), FakeEmailAccountsRepository.correctCode);
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Gmail'));
      await tester.pumpAndSettle();
      expect(emails.linkedEmail, 'asha@gmail.com');
      expect(find.text('Gmail added'), findsOneWidget);
      expect(find.text('asha@gmail.com'), findsOneWidget, reason: 'Settings now shows the Gmail');
    });

    testWidgets('says so when the Gmail already has 3 accounts', (tester) async {
      final emails = FakeEmailAccountsRepository();
      await pumpProCapApp(tester, emailAccounts: emails);
      await sendCodeTo(tester, 'asha@gmail.com');

      emails.nextError = const LoginException('email_full');
      await tester.enterText(find.widgetWithText(TextField, '6-digit code'), FakeEmailAccountsRepository.correctCode);
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Gmail'));
      await tester.pumpAndSettle();
      expect(find.text('This Gmail already has 3 ProCap accounts.'), findsOneWidget);
      expect(emails.linkedEmail, isNull);
    });
  });
}
