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
  const LoginException(this.code, {this.choices = const []});

  final String code;

  /// For `choose_account`: the usernames on the number, to pick the one to reset ("" for one without a username).
  final List<String> choices;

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
      final rows = await _client.rpc<List<dynamic>>(
        'login_handle',
        params: {'identifier': identifier, 'password': password},
      );
      if (rows.isEmpty) throw const LoginException('wrong_login');
      final row = rows.first as Map<String, dynamic>;
      return (email: row['email'] as String?, phone: row['phone'] as String?);
    } on PostgrestException catch (error) {
      throw _refused(error);
    }
  }

  /// Whether [password] is the signed-in person's current password; the server allows 5 tries per 15 minutes.
  Future<bool> checkMyPassword(String password) async {
    try {
      return await _client.rpc<bool>('check_my_password', params: {'current_password': password});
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
      'action': 'create',
      'phone': phoneE164,
      'code': code,
      'username': username,
      'password': password,
    });
    return body['email'] as String;
  }

  /// Forgot password: sends a code to the phone (or, without one, the email) of the account for [identifier].
  /// Returns `sms` or `email`, so the screen can say where to look.
  Future<String> sendResetCode(String identifier) async {
    final body = await _signup({'action': 'reset-send', 'identifier': identifier});
    return body['via'] as String;
  }

  /// Sets a new [password] once [code] is right; returns the account's username, if it has one.
  /// Throws [LoginException] `choose_account` with [LoginException.choices] when the number has several accounts:
  /// call again with one of them as [username].
  Future<String?> resetPassword({
    required String identifier,
    required String code,
    required String password,
    String? username,
  }) async {
    final body = await _signup({
      'action': 'reset',
      'identifier': identifier,
      'code': code,
      'password': password,
      'username': ?username,
    });
    return body['username'] as String?;
  }

  Future<Map<String, dynamic>> _signup(Map<String, String> body) async {
    try {
      final response = await _client.functions.invoke('phone-signup', body: body);
      return response.data as Map<String, dynamic>;
    } on FunctionException catch (error) {
      final details = error.details;
      if (details is! Map || details['error'] is! String) throw const LoginException('server');
      final choices = details['usernames'];
      throw LoginException(
        details['error'] as String,
        choices: choices is List
            ? [
                for (final name in choices)
                  if (name is String) name,
              ]
            : const [],
      );
    }
  }

  /// The database raises the reason as the message (for example `username_taken`, `too_many_tries`).
  static Exception _refused(PostgrestException error) =>
      RegExp(r'^[a-z_]+$').hasMatch(error.message) ? LoginException(error.message) : error;
}
