import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/auth/sign_in_return.dart';
import 'package:procap/l10n/app_localizations.dart';

void main() {
  // What Supabase sent back when the Google account already belonged to another ProCap account (2026-12-19).
  final takenGoogle = Uri.parse(
    'https://procap-app.vercel.app/?error=server_error&error_code=identity_already_exists'
    '&error_description=Identity+is+already+linked+to+another+user'
    '#error=server_error&error_code=identity_already_exists&error_description=Identity+is+already+linked+to+another+user&sb=',
  );

  test('the error code is read from the address, after ? or #', () {
    expect(authErrorInLink(takenGoogle)?.code, 'identity_already_exists');
    expect(
      authErrorInLink(Uri.parse('https://x.app/#/error=server_error&error_code=bad_oauth_state'))?.code,
      'bad_oauth_state',
    );
  });

  test('ordinary addresses have no error', () {
    expect(authErrorInLink(Uri.parse('https://procap-app.vercel.app/')), isNull);
    expect(authErrorInLink(Uri.parse('https://procap-app.vercel.app/#/profile')), isNull);
    expect(authErrorInLink(Uri.parse('https://procap-app.vercel.app/u/AB12CD34')), isNull);
  });

  test('a location that is only the error is not a page', () {
    expect(isSignInErrorLocation('/error=server_error&error_code=identity_already_exists&sb='), isTrue);
    expect(isSignInErrorLocation('/profile/settings'), isFalse);
  });

  testWidgets('opening on the error says in plain words what happened', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SignInReturnMessage(link: takenGoogle, child: const Scaffold()),
      ),
    );
    await tester.pump();

    expect(find.text('This Google account is already used by another ProCap account. Add it in Settings, then Email, with a code instead.'), findsOneWidget);
  });
}
