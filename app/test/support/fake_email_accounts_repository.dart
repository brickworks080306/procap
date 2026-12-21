import 'package:procap/features/auth/email_accounts_repository.dart';
import 'package:procap/features/auth/login_repository.dart';

import 'fake_auth_service.dart';

/// Stands in for several ProCap accounts on one Gmail in widget tests. [accounts] are the ones the signed-in person
/// may open; [correctCode] adds a Gmail.
class FakeEmailAccountsRepository implements EmailAccountsRepository {
  FakeEmailAccountsRepository({this.accounts = const [], this.linkedEmail});

  static const correctCode = FakeAuthService.correctCode;

  List<EmailAccount> accounts;
  String? linkedEmail;

  /// Gmails a code was sent to, and accounts opened instead of the signed-in one.
  final List<String> codesSentTo = [];
  final List<String> opened = [];

  /// When set, the next call that can fail fails with this.
  Object? nextError;

  void _failIfAsked() {
    final error = nextError;
    if (error == null) return;
    nextError = null;
    throw error;
  }

  @override
  Future<List<EmailAccount>> myAccounts() async => accounts;

  @override
  Future<String?> myLinkedEmail() async => linkedEmail;

  @override
  Future<void> sendLinkCode(String email) async {
    _failIfAsked();
    codesSentTo.add(email);
  }

  @override
  Future<void> confirmLink({required String email, required String code}) async {
    _failIfAsked();
    if (code != correctCode) throw const LoginException('wrong_code');
    linkedEmail = email.toLowerCase();
  }

  @override
  Future<void> openAccount(String accountId) async {
    _failIfAsked();
    opened.add(accountId);
  }
}
