import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/friendly_error_message.dart';
import '../../l10n/app_localizations.dart';

/// The error Supabase put in the address when Google sign-in or "Connect Google" failed (after `?` or `#`), or null.
/// For example `identity_already_exists`: that Google account already belongs to another ProCap account.
AuthException? authErrorInLink(Uri link) {
  final Map<String, String> afterHash = link.fragment.contains('=')
      ? Uri.splitQueryString(link.fragment.replaceFirst(RegExp('^/'), ''))
      : const {};
  final params = {...link.queryParameters, ...afterHash};
  final code = params['error_code'] ?? params['error'];
  if (code == null || code.isEmpty) return null;
  return AuthException(params['error_description'] ?? code, code: code);
}

/// A router location that is only that error (the web app reads what follows `#` as a page), not a real page.
bool isSignInErrorLocation(String location) => location.contains('error_code=') || location.startsWith('/error=');

/// Says in plain words why a Google sign-in or connect failed, once, when the app opens on the error.
class SignInReturnMessage extends StatefulWidget {
  const SignInReturnMessage({super.key, required this.child, this.link});

  final Widget child;

  /// The address the app opened on; [Uri.base] when not given (tests pass their own).
  final Uri? link;

  @override
  State<SignInReturnMessage> createState() => _SignInReturnMessageState();
}

class _SignInReturnMessageState extends State<SignInReturnMessage> {
  @override
  void initState() {
    super.initState();
    final error = authErrorInLink(widget.link ?? Uri.base);
    if (error == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final message = friendlyErrorMessage(error, AppLocalizations.of(context));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 6)));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
