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
import 'phone_number.dart';
import '../../core/widgets/procap_wordmark.dart';

/// Signing up: a phone number or an email gets a 6-digit code that proves it is the person's, or Google does it.
/// Then they pick a username and password.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _contact = TextEditingController();
  bool _byEmail = false;
  bool _sending = false;
  String? _error;

  String? get _phoneE164 => toIndianMobileE164(_contact.text);
  String get _email => _contact.text.trim().toLowerCase();
  bool get _ready => _byEmail ? isEmailAddress(_email) : _phoneE164 != null;

  @override
  void dispose() {
    _contact.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_ready || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      if (_byEmail) {
        await ref.read(authServiceProvider).sendEmailCode(_email);
        if (mounted) context.push('/signup/email', extra: _email);
      } else {
        final phone = _phoneE164!;
        await ref.read(loginRepositoryProvider).sendSignupCode(phone);
        if (mounted) context.push('/signup/phone', extra: phone);
      }
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            const SizedBox(height: Spacing.x4),
            const ProcapWordmark(),
            const SizedBox(height: Spacing.x8),
            Text(l10n.signupTitle, style: textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(l10n.signupSubtitle, style: textTheme.bodyLarge?.copyWith(color: secondary)),
            const SizedBox(height: Spacing.x6),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, icon: const Icon(Icons.phone_android), label: Text(l10n.signupWithPhone)),
                ButtonSegment(value: true, icon: const Icon(Icons.mail_outline), label: Text(l10n.signupWithEmail)),
              ],
              selected: {_byEmail},
              onSelectionChanged: (choice) => setState(() {
                _byEmail = choice.first;
                _contact.clear();
                _error = null;
              }),
            ),
            const SizedBox(height: Spacing.x6),
            TextField(
              key: ValueKey(_byEmail),
              controller: _contact,
              autofocus: true,
              autocorrect: false,
              keyboardType: _byEmail ? TextInputType.emailAddress : TextInputType.phone,
              autofillHints: [_byEmail ? AutofillHints.email : AutofillHints.telephoneNumberNational],
              inputFormatters: _byEmail ? null : const [IndianMobileInputFormatter()],
              decoration: InputDecoration(
                labelText: _byEmail ? l10n.emailLabel : l10n.phoneLabel,
                prefixText: _byEmail ? null : '+91  ',
                errorText: _error,
                errorMaxLines: 4,
              ),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _sendCode(),
            ),
            const SizedBox(height: Spacing.x6),
            FilledButton(
              onPressed: _ready && !_sending ? _sendCode : null,
              child: _sending ? const ButtonSpinner() : Text(l10n.getCode),
            ),
            const SizedBox(height: Spacing.x6),
            GoogleButton(onError: (message) => setState(() => _error = message)),
            const SizedBox(height: Spacing.x8),
            TextButton(onPressed: () => context.go('/login'), child: Text(l10n.haveAccount)),
          ],
        ),
      ),
    );
  }
}

/// A plausible email address: something, @, and a domain with a dot. The code sent to it proves the rest.
bool isEmailAddress(String text) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text);
