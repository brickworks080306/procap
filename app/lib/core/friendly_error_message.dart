import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/login_repository.dart';
import '../l10n/app_localizations.dart';

/// A short, friendly message for a failed network or sign-in step, telling the person what to do next.
String friendlyErrorMessage(Object error, AppLocalizations l10n) {
  if (error is SocketException || error is AuthRetryableFetchException) return l10n.errorNoInternet;
  if (error is LoginException) {
    return switch (error.code) {
      'wrong_login' => l10n.errorWrongLogin,
      'wrong_current_password' => l10n.errorWrongCurrentPassword,
      'wrong_code' || 'expired' => l10n.errorWrongCode,
      'too_many_tries' || 'too_many_codes' => l10n.errorTooManyTries,
      'username_taken' => l10n.errorUsernameTaken,
      'username_invalid' => l10n.errorUsernameInvalid,
      'username_reserved' => l10n.errorUsernameReserved,
      'username_too_soon' => l10n.errorUsernameTooSoon,
      'number_full' => l10n.errorNumberFull,
      'password_invalid' => l10n.errorPasswordShort,
      'sms_not_ready' => l10n.errorSmsNotReady,
      'sms_failed' => l10n.errorSmsFailed,
      'email_failed' => l10n.errorEmailFailed,
      // From the email-accounts server function (ADR 0020).
      'email_full' => l10n.errorEmailFull,
      'has_email' => l10n.errorHasEmail,
      'sign_in_again' => l10n.errorSignInAgain,
      'email_invalid' => l10n.errorEmailInvalid,
      _ => l10n.errorGeneric,
    };
  }
  if (error is AuthException) {
    return switch (error.code) {
      'otp_expired' || 'invalid_credentials' => l10n.errorWrongCode,
      'over_sms_send_rate_limit' || 'over_request_rate_limit' => l10n.errorTooManyTries,
      // Set on the third confirmed violation (resolve_reports in the database).
      'user_banned' => l10n.errorAccountClosed,
      // Supabase's own password rule, if it is stricter than the app's 8 characters.
      'weak_password' => l10n.errorPasswordShort,
      'identity_already_exists' => l10n.errorGoogleTaken,
      _ => l10n.errorGeneric,
    };
  }
  if (error is PostgrestException) {
    switch (error.message) {
      // Raised by the database's posting limits (private.enforce_rate_limit).
      case 'rate_limited':
        return l10n.errorPostingTooFast;
      // Raised by start_direct_conversation() after the free chats with non-connections.
      case 'stranger_chat_limit':
        return l10n.errorStrangerChatLimit;
      // Raised by create_group() and add_group_members().
      case 'not_connected':
        return l10n.errorNotConnected;
      // Raised by join_community_group().
      case 'removed_from_group':
        return l10n.errorRemovedFromGroup;
      // Raised by accept_team_invite() when joining would put someone under their own team.
      case 'team_loop':
        return l10n.errorTeamLoop;
      // Raised by submit_business_application().
      case 'gst_already_registered':
        return l10n.errorGstTaken;
      case 'already_waiting':
        return l10n.errorAlreadyWaiting;
      case 'too_many':
        return l10n.errorTooManyToday;
    }
  }
  return l10n.errorGeneric;
}
