import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';
import 'google_button.dart';
import 'login_repository.dart';
import 'password_field.dart';
import '../../core/widgets/procap_wordmark.dart';

/// Logging in, like Instagram: username, phone number or email, and the password. A code by SMS and Google are the
/// other ways in; new people tap Create new account.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _working = false;
  String? _error;

  bool get _ready => _identifier.text.trim().isNotEmpty && _password.text.isNotEmpty;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    if (!_ready || _working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final account = await ref.read(loginRepositoryProvider).findAccount(_identifier.text.trim(), _password.text);
      await ref
          .read(authServiceProvider)
          .signInWithPassword(email: account.email, phone: account.phone, password: _password.text);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _clearError() => setState(() => _error = null);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(Spacing.x6),
            children: [
              const SizedBox(height: Spacing.x4),
              const ProcapWordmark(),
              const SizedBox(height: Spacing.x8),
              Text(l10n.loginWithPasswordTitle, style: textTheme.headlineSmall),
              const SizedBox(height: Spacing.x6),
              TextField(
                controller: _identifier,
                autocorrect: false,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                decoration: InputDecoration(labelText: l10n.loginIdentifierLabel),
                onChanged: (_) => _clearError(),
              ),
              const SizedBox(height: Spacing.x4),
              PasswordField(
                controller: _password,
                label: l10n.passwordLabel,
                onChanged: (_) => _clearError(),
                onSubmitted: (_) => _logIn(),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => context.push('/login/forgot', extra: _identifier.text.trim()),
                  child: Text(l10n.forgotPassword),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: Spacing.x3),
                Text(_error!, style: textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: Spacing.x6),
              FilledButton(
                onPressed: _ready && !_working ? _logIn : null,
                child: _working ? const ButtonSpinner() : Text(l10n.logIn),
              ),
              const SizedBox(height: Spacing.x2),
              TextButton(onPressed: () => context.push('/login/phone'), child: Text(l10n.loginWithCode)),
              const SizedBox(height: Spacing.x4),
              GoogleButton(onError: (message) => setState(() => _error = message)),
              const SizedBox(height: Spacing.x8),
              OutlinedButton(onPressed: () => context.go('/signup'), child: Text(l10n.createNewAccount)),
            ],
          ),
        ),
      ),
    );
  }
}
