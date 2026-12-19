import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';
import 'login_repository.dart';
import 'password_field.dart';

/// Forgot password: username, phone or email → a code to the account's phone (or email) → a new password, then
/// straight in. A number with several accounts asks which one first.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.identifier = '', this.signedIn = false});

  /// What the person had typed on the login screen (or their username, from Settings), so they need not type it again.
  final String identifier;

  /// Opened from Settings → Password: after the reset it goes back to Settings instead of signing in.
  final bool signedIn;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _identifier = TextEditingController(text: widget.identifier);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// `sms` or `email` once a code is sent.
  String? _sentBy;
  List<String> _choices = const [];
  bool _working = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() step) async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await step();
    } catch (error) {
      if (!mounted) return;
      if (error is LoginException && error.code == 'choose_account') {
        setState(() => _choices = error.choices);
      } else {
        setState(() => _error = friendlyErrorMessage(error, AppLocalizations.of(context)));
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
    final via = await ref.read(loginRepositoryProvider).sendResetCode(_identifier.text.trim());
    if (mounted) setState(() => _sentBy = via);
  });

  Future<void> _savePassword([String? username]) => _run(() async {
    final repository = ref.read(loginRepositoryProvider);
    final name = await repository.resetPassword(
      identifier: _identifier.text.trim(),
      code: _code.text.trim(),
      password: _password.text,
      username: username,
    );
    if (widget.signedIn) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).passwordSaved)));
      context.go('/profile/settings');
      return;
    }
    // Straight in with the new password; the router then leaves the login screens.
    final account = await repository.findAccount(
      name ?? (username == null || username.isEmpty ? _identifier.text.trim() : username),
      _password.text,
    );
    await ref
        .read(authServiceProvider)
        .signInWithPassword(email: account.email, phone: account.phone, password: _password.text);
  });

  void _clearError() => setState(() => _error = null);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final sentBy = _sentBy;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(l10n.forgotPasswordTitle, style: textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(
              sentBy == null
                  ? l10n.forgotPasswordSubtitle
                  : (sentBy == 'email' ? l10n.resetCodeSentEmail : l10n.resetCodeSentSms),
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: Spacing.x6),
            TextField(
              controller: _identifier,
              enabled: sentBy == null,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: l10n.loginIdentifierLabel),
              onChanged: (_) => setState(_clearError),
            ),
            if (sentBy != null) ...[
              const SizedBox(height: Spacing.x4),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
                decoration: InputDecoration(labelText: l10n.codeLabel),
                onChanged: (_) => setState(_clearError),
              ),
              const SizedBox(height: Spacing.x4),
              PasswordField(
                controller: _password,
                label: l10n.newPasswordLabel,
                helper: l10n.passwordHint,
                newPassword: true,
                onChanged: (_) => setState(_clearError),
              ),
              const SizedBox(height: Spacing.x4),
              PasswordField(
                controller: _confirm,
                label: l10n.confirmPasswordLabel,
                newPassword: true,
                mustMatch: _password,
                onChanged: (_) => setState(_clearError),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Spacing.x3),
              Text(_error!, style: textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: Spacing.x6),
            if (_choices.isNotEmpty) ...[
              Text(l10n.resetChooseAccount, style: textTheme.titleMedium),
              const SizedBox(height: Spacing.x3),
              for (final name in _choices) ...[
                OutlinedButton(
                  onPressed: _working ? null : () => _savePassword(name),
                  child: Text(name.isEmpty ? l10n.resetAccountWithoutUsername : '@$name'),
                ),
                const SizedBox(height: Spacing.x2),
              ],
            ] else if (sentBy == null)
              FilledButton(
                onPressed: _identifier.text.trim().isNotEmpty && !_working ? _sendCode : null,
                child: _working ? const ButtonSpinner() : Text(l10n.getCode),
              )
            else ...[
              FilledButton(
                onPressed:
                    _code.text.trim().length >= 6 &&
                        isGoodPassword(_password.text) &&
                        _confirm.text == _password.text &&
                        !_working
                    ? () => _savePassword()
                    : null,
                child: _working ? const ButtonSpinner() : Text(l10n.saveNewPassword),
              ),
              const SizedBox(height: Spacing.x2),
              TextButton(onPressed: _working ? null : _sendCode, child: Text(l10n.resendCode)),
            ],
          ],
        ),
      ),
    );
  }
}
