import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService(Supabase.instance.client.auth));

/// Emits on every sign-in and sign-out; watch it to react to either.
final authChangesProvider = StreamProvider<String?>((ref) => ref.watch(authServiceProvider).changes);

/// Password log-in, codes by SMS or email, and Google. Screens and tests use this, never the Supabase SDK directly.
class AuthService {
  AuthService(this._auth);

  final GoTrueClient _auth;

  bool get isSignedIn => _auth.currentSession != null;

  /// The signed-in person's id, or null when signed out.
  String? get currentUserId => _auth.currentUser?.id;

  /// The signed-in person's id (null when signed out) each time it changes, not on hourly token refreshes, which would
  /// otherwise restart setup checks and reload screens. It carries the id, not just "something changed": Riverpod
  /// drops an update equal to the last one, so the empty signed-out start and a sign-in must differ.
  Stream<String?> get changes => _auth.onAuthStateChange.map((state) => state.session?.user.id).distinct();

  /// Sends a 6-digit code by SMS to [phoneE164], for example +919876543210, to log in to the account made with that
  /// number. It makes no new account: new accounts sign up with a username and password.
  Future<void> sendCode(String phoneE164) => _auth.signInWithOtp(phone: phoneE164, shouldCreateUser: false);

  Future<void> verifyCode({required String phoneE164, required String code}) =>
      _auth.verifyOTP(phone: phoneE164, token: code, type: OtpType.sms);

  /// Sends a 6-digit code to [email] to sign up with it (or log in, if it already has an account).
  Future<void> sendEmailCode(String email) => _auth.signInWithOtp(email: email);

  Future<void> verifyEmailCode({required String email, required String code}) =>
      _auth.verifyOTP(email: email, token: code, type: OtpType.email);

  /// Logs in with a password to the account [email] or [phone] (91 and 10 digits) names.
  Future<void> signInWithPassword({String? email, String? phone, required String password}) => email != null
      ? _auth.signInWithPassword(email: email, password: password)
      : _auth.signInWithPassword(phone: '+$phone', password: password);

  /// Sets or changes the signed-in person's password.
  Future<void> setPassword(String password) => _auth.updateUser(UserAttributes(password: password));

  /// Whether Google is connected to the account, so it can sign in with either.
  bool get hasGoogle => _auth.currentUser?.identities?.any((identity) => identity.provider == 'google') ?? false;

  /// Opens Google's sign-in page; the app comes back signed in (the web demo reloads, Android returns through
  /// [_googleReturnLink]).
  Future<void> signInWithGoogle() => _auth.signInWithOAuth(OAuthProvider.google, redirectTo: _googleReturn);

  /// Connects Google to the signed-in account (Settings), so either signs in to it.
  Future<void> connectGoogle() => _auth.linkIdentity(OAuthProvider.google, redirectTo: _googleReturn);

  Future<void> signOut() => _auth.signOut();

  static const _googleReturnLink = 'in.brickbytes.procap://login-callback';
  // The web demo comes back to its own address, wherever it is served. The ending "/" matters: Supabase's allowed
  // return addresses are patterns like https://procap-app.vercel.app/**, which a bare origin does not match.
  static String get _googleReturn => kIsWeb ? '${Uri.base.origin}/' : _googleReturnLink;
}
