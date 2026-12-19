import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// A password box with an eye button to show what was typed, like Instagram's.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.helper,
    this.newPassword = false,
    this.mustMatch,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;

  /// A new password: the phone offers to make and save one instead of filling a saved one.
  final bool newPassword;

  /// For "Confirm password": the new password this box must repeat; a mismatch shows under the box.
  final TextEditingController? mustMatch;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final typed = widget.controller.text;
    final mismatch = widget.mustMatch != null && typed.isNotEmpty && typed != widget.mustMatch!.text;
    return TextField(
      controller: widget.controller,
      obscureText: !_shown,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [widget.newPassword ? AutofillHints.newPassword : AutofillHints.password],
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        errorText: mismatch ? l10n.errorPasswordsDontMatch : null,
        suffixIcon: IconButton(
          tooltip: _shown ? l10n.hidePassword : l10n.showPassword,
          icon: Icon(_shown ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          onPressed: () => setState(() => _shown = !_shown),
        ),
      ),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }
}

/// The app's password rule: at least 8 characters (the server allows up to 72).
bool isGoodPassword(String password) => password.length >= 8 && password.length <= 72;

/// A username in the server's form: 3 to 30 small letters, numbers, dots and underscores, with no dot at either end
/// and no two dots in a row.
bool isGoodUsername(String username) =>
    RegExp(r'^(?!\.)(?!.*\.\.)(?!.*\.$)[a-z0-9._]{3,30}$').hasMatch(username.trim().toLowerCase());
