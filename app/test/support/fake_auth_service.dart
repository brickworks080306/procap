import 'dart:async';

import 'package:procap/features/auth/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Stands in for Supabase Auth in widget tests. [correctCode] signs in; anything else is a wrong code.
class FakeAuthService implements AuthService {
  FakeAuthService({this.isSignedIn = false});

  static const correctCode = '123456';
  static const userId = 'a0000000-0000-0000-0000-000000000001';

  final _changes = StreamController<String?>.broadcast();

  /// Numbers a code was sent to, in order.
  final List<String> codesSentTo = [];

  /// When set, the next sendCode call fails with this error.
  Object? sendCodeError;

  @override
  bool isSignedIn;

  @override
  String? get currentUserId => isSignedIn ? userId : null;

  @override
  Stream<String?> get changes => _changes.stream;

  @override
  Future<void> sendCode(String phoneE164) async {
    final error = sendCodeError;
    if (error != null) {
      sendCodeError = null;
      throw error;
    }
    codesSentTo.add(phoneE164);
  }

  @override
  Future<void> verifyCode({required String phoneE164, required String code}) async {
    if (code != correctCode) throw const AuthApiException('Token has expired or is invalid', code: 'otp_expired');
    isSignedIn = true;
    _changes.add(userId);
  }

  @override
  bool hasGoogle = false;

  /// How many times Google sign-in, and connecting Google, were started.
  int googleSignIns = 0;
  int googleConnects = 0;

  /// Email addresses a sign-up code was sent to, in order.
  final List<String> emailCodesSentTo = [];

  /// Password sign-ins: the email or phone and password used.
  final List<({String? email, String? phone, String password})> passwordSignIns = [];

  /// Passwords set or changed, in order.
  final List<String> passwordsSet = [];

  @override
  Future<void> signInWithGoogle() async {
    googleSignIns++;
    isSignedIn = true;
    hasGoogle = true;
    _changes.add(userId);
  }

  @override
  Future<void> connectGoogle() async {
    googleConnects++;
    hasGoogle = true;
  }

  @override
  Future<void> sendEmailCode(String email) async => emailCodesSentTo.add(email);

  @override
  Future<void> verifyEmailCode({required String email, required String code}) async {
    if (code != correctCode) throw const AuthApiException('Token has expired or is invalid', code: 'otp_expired');
    isSignedIn = true;
    _changes.add(userId);
  }

  @override
  Future<void> signInWithPassword({String? email, String? phone, required String password}) async {
    passwordSignIns.add((email: email, phone: phone, password: password));
    isSignedIn = true;
    _changes.add(userId);
  }

  @override
  Future<void> setPassword(String password) async => passwordsSet.add(password);

  @override
  Future<void> signOut() async {
    isSignedIn = false;
    _changes.add(null);
  }
}
