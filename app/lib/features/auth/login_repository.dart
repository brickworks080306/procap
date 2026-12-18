import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final loginRepositoryProvider = Provider<LoginRepository>((ref) => LoginRepository(Supabase.instance.client));

/// Someone's username, shown as @username on their profile (null until they pick one).
final usernameProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, userId) => ref.watch(loginRepositoryProvider).usernameOf(userId),
);

/// What an account still lacks to log in with a password: older accounts are asked once.
typedef LoginSetup = ({bool hasUsername, bool hasPassword});

/// The account a username, phone or email and password belong to: sign in with [email], or with [phone] when the
/// account has no email (older phone accounts).
typedef FoundAccount = ({String? email, String? phone});

/// A step of logging in or signing up the server refused; [code] says why (for example `username_taken`).
class LoginException implements Exception {
  const LoginException(this.code);

  final String code;

  @override
  String toString() => 'LoginException($code)';
}

/// Usernames, password log-in and signing up with a phone number (plan: docs/plans/password-and-username-plan.md).
class LoginRepository {
  LoginRepository(this._client);

  final SupabaseClient _client;

  Future<LoginSetup> mySetup() async {
    final rows = await _client.rpc<List<dynamic>>('my_login_setup');
    final row = rows.first as Map<String, dynamic>;
    return (hasUsername: row['has_username'] as bool, hasPassword: row['has_password'] as bool);
  }

  /// The account for [identifier] (username, phone number or email) whose password is [password].
  /// Throws [LoginException] `wrong_login` when there is none, the same whether the name or the password is wrong.
  Future<FoundAccount> findAccount(String identifier, String password) async {
    try {
      final rows = await _client.rpc<List<dynamic>>('login_handle', params: {'identifier': identifier, 'password': password});
      if (rows.isEmpty) throw const LoginException('wrong_login');
      final row = rows.first as Map<String, dynamic>;
      return (email: row['email'] as String?, phone: row['phone'] as String?);
    } on PostgrestException catch (error) {
      throw _refused(error);
    }
  }

  Future<bool> usernameAvailable(String username) =>
      _client.rpc<bool>('username_available', params: {'wanted': username});

  /// Saves the signed-in person's username; returns it as saved (small letters).
  Future<String> setUsername(String username) async {
    try {
      return await _client.rpc<String>('set_my_username', params: {'new_username': username});
    } on PostgrestException catch (error) {
      throw _refused(error);
    }
  }

  /// The username of [userId], or null if they have none yet.
  Future<String?> usernameOf(String userId) async {
    final row = await _client.from('usernames').select('username').eq('user_id', userId).maybeSingle();
    return row?['username'] as String?;
  }

  /// Sends a sign-up code by SMS to [phoneE164] (+91 and 10 digits).
  Future<void> sendSignupCode(String phoneE164) => _signup({'action': 'send', 'phone': phoneE164});

  /// Makes a new account on [phoneE164] and returns the address to sign in to it with [password].
  Future<String> createPhoneAccount({
    required String phoneE164,
    required String code,
    required String username,
    required String password,
  }) async {
    final body = await _signup({
      'action': 'create', 'phone': phoneE164, 'code': code, 'username': username, 'password': password,
    });
    return body['email'] as String;
  }

  Future<Map<String, dynamic>> _signup(Map<String, String> body) async {
    try {
      final response = await _client.functions.invoke('phone-signup', body: body);
      return response.data as Map<String, dynamic>;
    } on FunctionException catch (error) {
      final details = error.details;
      throw LoginException(details is Map && details['error'] is String ? details['error'] as String : 'server');
    }
  }

  /// The database raises the reason as the message (for example `username_taken`, `too_many_tries`).
  static Exception _refused(PostgrestException error) =>
      RegExp(r'^[a-z_]+$').hasMatch(error.message) ? LoginException(error.message) : error;
}
