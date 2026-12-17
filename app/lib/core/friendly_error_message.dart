import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';

/// A short, friendly message for a failed network or sign-in step, telling the person what to do next.
String friendlyErrorMessage(Object error, AppLocalizations l10n) {
  if (error is SocketException || error is AuthRetryableFetchException) return l10n.errorNoInternet;
  if (error is AuthException) {
    return switch (error.code) {
      'otp_expired' || 'invalid_credentials' => l10n.errorWrongCode,
      'over_sms_send_rate_limit' || 'over_request_rate_limit' => l10n.errorTooManyTries,
      // Set on the third confirmed violation (resolve_reports in the database).
      'user_banned' => l10n.errorAccountClosed,
      // A Google account tried to confirm a number that another account already uses (one phone, one account).
      'phone_exists' => l10n.errorPhoneTaken,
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
