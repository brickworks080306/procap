import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_login_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> continueWithGoogle(WidgetTester tester) async {
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new Google account picks a username and password once, then opens Home', (tester) async {
    final auth = FakeAuthService();
    final logins = FakeLoginRepository(hasUsername: false, hasPassword: false, auth: auth);
    await pumpProCapApp(tester, auth: auth, logins: logins, profiles: FakeProfileRepository(profileExists: true));

    await continueWithGoogle(tester);
    expect(auth.googleSignIns, 1);
    expect(find.text('Set your username and password'), findsOneWidget);
    expect(find.byType(ProcapDock), findsNothing, reason: 'nothing else opens before the login details are set');

    await tester.enterText(find.widgetWithText(TextField, 'Username'), 'Asha.Meena');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'long enough');
    await tester.enterText(find.widgetWithText(TextField, 'Confirm password'), 'long enough');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(logins.username, 'asha.meena');
    expect(auth.passwordsSet, ['long enough']);
    expect(find.byType(ProcapDock), findsOneWidget);
  });

  testWidgets('Google is offered on the sign-up screen too', (tester) async {
    final auth = (await pumpProCapApp(tester, auth: FakeAuthService())).auth;
    await tester.tap(find.text('Create new account'));
    await tester.pumpAndSettle();

    await continueWithGoogle(tester);
    expect(auth.googleSignIns, 1);
  });

  testWidgets('Settings connects Google to an account', (tester) async {
    final auth = (await pumpProCapApp(tester)).auth;
    await tapInSettings(tester, 'Connect Google');
    expect(auth.googleConnects, 1);
  });

  testWidgets('Settings shows when Google is already connected', (tester) async {
    await pumpProCapApp(tester, auth: FakeAuthService(isSignedIn: true)..hasGoogle = true);
    await tapInSettings(tester, 'Google connected');
    expect(find.text('Connect Google'), findsNothing);
  });
}
