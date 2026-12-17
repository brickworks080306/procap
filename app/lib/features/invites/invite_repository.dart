import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/preferences.dart';

final inviteRepositoryProvider = Provider<InviteRepository>(
  (ref) => InviteRepository(Supabase.instance.client, ref.watch(sharedPreferencesProvider)),
);

/// Share codes as the database makes them: 8 letters and digits without look-alikes.
final _shareCodePattern = RegExp(r'^[a-hj-km-np-z2-9]{8}$');

/// The share code in a Play Store install referrer such as `ref=ab3cd4ef` (set by the web page's Get your own
/// button), or null if there is none or it is not a share code.
String? inviteCodeFromReferrer(String? referrer) {
  if (referrer == null || referrer.isEmpty) return null;
  final code = Uri.splitQueryString(referrer)['ref'];
  return code != null && _shareCodePattern.hasMatch(code) ? code : null;
}

/// The share code in an invite link the app was opened with, `/u/ab3cd4ef` (a profile link from a share card), or
/// null for any other screen.
String? inviteCodeFromLink(String location) {
  final code = RegExp(r'^/u/([^/?#]+)/?$').firstMatch(location)?.group(1);
  return code != null && _shareCodePattern.hasMatch(code) ? code : null;
}

/// Who invited a new person (Task 6.4), and the person an invite link points to.
class InviteRepository {
  InviteRepository(this._client, this._preferences);

  final SupabaseClient _client;
  final SharedPreferences _preferences;

  static const _pendingLinkKey = 'pending_invite_link_code';

  /// Keeps the code of an invite link opened before setup finished, so setup can record it. The app was already
  /// installed, so the Play Store referrer does not carry this one.
  Future<void> rememberLink(String code) => _preferences.setString(_pendingLinkKey, code);

  /// Records the inviter when setup finishes: the invite link the app was opened with, else the code the Play Store
  /// install carried (Android only; iPhones get links once Universal Links are set up, which needs the Apple account).
  /// The server keeps only the first invite, and only in the person's first week.
  Future<void> record() async {
    final code = await codeToRecord();
    if (code != null) await _client.rpc<bool>('record_invite', params: {'code': code});
    await _preferences.remove(_pendingLinkKey);
  }

  /// The invite link's code if the app was opened with one before setup, else the install's.
  @visibleForTesting
  Future<String?> codeToRecord() async => _preferences.getString(_pendingLinkKey) ?? await _codeFromInstall();

  Future<String?> _codeFromInstall() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    return inviteCodeFromReferrer((await PlayInstallReferrer.installReferrer).installReferrer);
  }

  /// The person whose invite link this is, or null when the code belongs to no one the signed-in person may see.
  Future<String?> personIdForCode(String code) async {
    final row = await _client.from('profiles').select('id').eq('share_code', code).maybeSingle();
    return row?['id'] as String?;
  }
}

/// The person an opened invite link points to.
final personIdForInviteCodeProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, code) => ref.watch(inviteRepositoryProvider).personIdForCode(code),
);
