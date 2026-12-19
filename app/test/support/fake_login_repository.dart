import 'package:procap/features/auth/login_repository.dart';

import 'fake_auth_service.dart';

/// Stands in for usernames, password log-in and phone sign-up in widget tests. By default the account already has a
/// username and password; [password] is the one that logs in.
class FakeLoginRepository implements LoginRepository {
  FakeLoginRepository({this.hasUsername = true, this.hasPassword = true, this.auth});

  static const password = 'right password';

  bool hasUsername;
  bool hasPassword;

  /// When given, a password set through it counts as the account's password.
  final FakeAuthService? auth;

  /// Usernames other people already have.
  final Set<String> taken = {'taken.name'};

  /// The signed-in person's username, once set.
  String? username;

  /// Numbers a sign-up code was sent to, and the phone accounts made.
  final List<String> signupCodesSentTo = [];
  final List<({String phone, String username})> phoneAccounts = [];

  /// Forgot password: who asked for a code, the usernames on the number (several make the person pick one), and the
  /// reset made, whose password then logs in.
  final List<String> resetCodesSentTo = [];
  List<String> accountsOnNumber = const [];
  ({String identifier, String password, String? username})? reset;

  /// When set, the next call that can fail fails with this.
  Object? nextError;

  void _failIfAsked() {
    final error = nextError;
    if (error == null) return;
    nextError = null;
    throw error;
  }

  @override
  Future<LoginSetup> mySetup() async =>
      (hasUsername: hasUsername, hasPassword: hasPassword || (auth?.passwordsSet.isNotEmpty ?? false));

  @override
  Future<FoundAccount> findAccount(String identifier, String password) async {
    _failIfAsked();
    if (password != FakeLoginRepository.password && password != reset?.password) {
      throw const LoginException('wrong_login');
    }
    return (email: '$identifier@accounts.test', phone: null);
  }

  @override
  Future<bool> checkMyPassword(String password) async {
    _failIfAsked();
    return password == FakeLoginRepository.password || password == reset?.password;
  }

  @override
  Future<bool> usernameAvailable(String username) async => !taken.contains(username);

  @override
  Future<String> setUsername(String wanted) async {
    _failIfAsked();
    final name = wanted.toLowerCase();
    if (taken.contains(name)) throw const LoginException('username_taken');
    username = name;
    hasUsername = true;
    return name;
  }

  @override
  Future<String?> usernameOf(String userId) async => username;

  @override
  Future<void> sendSignupCode(String phoneE164) async {
    _failIfAsked();
    signupCodesSentTo.add(phoneE164);
  }

  @override
  Future<String> createPhoneAccount({
    required String phoneE164,
    required String code,
    required String username,
    required String password,
  }) async {
    _failIfAsked();
    if (code != FakeAuthService.correctCode) throw const LoginException('wrong_code');
    if (taken.contains(username)) throw const LoginException('username_taken');
    phoneAccounts.add((phone: phoneE164, username: username));
    this.username = username;
    return 'new-account@accounts.test';
  }

  @override
  Future<String> sendResetCode(String identifier) async {
    _failIfAsked();
    resetCodesSentTo.add(identifier);
    return identifier.contains('@') ? 'email' : 'sms';
  }

  @override
  Future<String?> resetPassword({
    required String identifier,
    required String code,
    required String password,
    String? username,
  }) async {
    _failIfAsked();
    if (code != FakeAuthService.correctCode) throw const LoginException('wrong_code');
    if (username == null && accountsOnNumber.length > 1) {
      throw LoginException('choose_account', choices: accountsOnNumber);
    }
    reset = (identifier: identifier, password: password, username: username);
    return username ?? identifier;
  }
}
