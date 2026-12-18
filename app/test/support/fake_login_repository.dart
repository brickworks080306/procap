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
    if (password != FakeLoginRepository.password) throw const LoginException('wrong_login');
    return (email: '$identifier@accounts.test', phone: null);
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
}
