import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login_repository.dart';

final emailAccountsRepositoryProvider =
    Provider<EmailAccountsRepository>((ref) => EmailAccountsRepository(Supabase.instance.client));

/// The Gmail linked to the signed-in account (its own, or one added by code), or null. Shown in Settings.
final myLinkedEmailProvider =
    FutureProvider.autoDispose<String?>((ref) => ref.watch(emailAccountsRepositoryProvider).myLinkedEmail());

/// One ProCap account on the person's Gmail, as the account picker shows it.
class EmailAccount {
  const EmailAccount({required this.userId, required this.fullName, this.username, this.avatarPath});

  final String userId;
  final String fullName;
  final String? username;
  final String? avatarPath;
}

/// Several ProCap accounts on one Gmail, at most 3 (ADR 0020): adding a Gmail by a code sent to it, and opening
/// another account on the Gmail after signing in with it.
class EmailAccountsRepository {
  EmailAccountsRepository(this._client);

  final SupabaseClient _client;

  /// The accounts the signed-in person may open with the Gmail they signed in with, themselves first.
  Future<List<EmailAccount>> myAccounts() async {
    final rows = await _client.rpc<List<dynamic>>('my_email_accounts');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        EmailAccount(
          userId: row['user_id'] as String,
          fullName: row['full_name'] as String,
          username: row['username'] as String?,
          avatarPath: row['avatar_path'] as String?,
        ),
    ];
  }

  Future<String?> myLinkedEmail() => _client.rpc<String?>('my_linked_email');

  /// Sends a 6-digit code to [email], to add it to the signed-in account.
  Future<void> sendLinkCode(String email) => _call({'action': 'send', 'email': email});

  /// Adds [email] to the signed-in account once [code] is right. Throws [LoginException] `email_full` when 3 accounts
  /// already use it.
  Future<void> confirmLink({required String email, required String code}) =>
      _call({'action': 'confirm', 'email': email, 'code': code});

  /// Opens [accountId] instead of the signed-in account: the server hands over a one-time key for it.
  Future<void> openAccount(String accountId) async {
    final body = await _call({'action': 'switch', 'account': accountId});
    await _client.auth.verifyOTP(type: OtpType.magiclink, tokenHash: body['token_hash'] as String);
  }

  Future<Map<String, dynamic>> _call(Map<String, String> body) async {
    try {
      final response = await _client.functions.invoke('email-accounts', body: body);
      return response.data as Map<String, dynamic>;
    } on FunctionException catch (error) {
      final details = error.details;
      throw LoginException(details is Map && details['error'] is String ? details['error'] as String : 'server');
    }
  }
}
