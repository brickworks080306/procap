import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/invites/invite_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('the share code is read from the Play Store install referrer', () {
    expect(inviteCodeFromReferrer('ref=ab3cd4ef'), 'ab3cd4ef');
    expect(inviteCodeFromReferrer('utm_source=google-play&ref=ab3cd4ef'), 'ab3cd4ef');
  });

  test('referrers without a real share code give none', () {
    expect(inviteCodeFromReferrer(null), isNull);
    expect(inviteCodeFromReferrer(''), isNull);
    expect(inviteCodeFromReferrer('utm_source=google-play&utm_medium=organic'), isNull);
    expect(inviteCodeFromReferrer('ref=ABCDEFGH'), isNull, reason: 'codes are lower case');
    expect(inviteCodeFromReferrer('ref=ab3cd4e0'), isNull, reason: 'no look-alike characters');
    expect(inviteCodeFromReferrer("ref=ab3cd4ef'; drop"), isNull);
  });

  test('the share code is read from an invite link the app opened, and nothing else', () {
    expect(inviteCodeFromLink('/u/ab3cd4ef'), 'ab3cd4ef');
    expect(inviteCodeFromLink('/u/ab3cd4ef/'), 'ab3cd4ef');
    expect(inviteCodeFromLink('/u/ABCDEFGH'), isNull);
    expect(inviteCodeFromLink('/u/ab3cd4ef/posts'), isNull);
    expect(inviteCodeFromLink('/home/people/ab3cd4ef'), isNull);
    expect(inviteCodeFromLink('/u/'), isNull);
  });

  test('an invite link opened before setup is the one setup records, once', () async {
    SharedPreferences.setMockInitialValues({});
    // An iPhone: no Play Store install code to fall back to.
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final invites = InviteRepository(SupabaseClient('http://localhost', 'test'), await SharedPreferences.getInstance());
    expect(await invites.codeToRecord(), isNull, reason: 'no link, and no Play Store install');
    await invites.rememberLink('ab3cd4ef');
    await invites.rememberLink('zz3cd4ef');
    expect(await invites.codeToRecord(), 'zz3cd4ef', reason: 'the latest link opened wins');
  });
}
