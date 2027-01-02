import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/setup_status.dart';
import 'auth_service.dart';
import 'phone_number.dart';

/// The person enters the code sent by SMS to a phone number (logging in with a code) or to an email (signing up with
/// an email). The router sends them on once the code is accepted.
class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key, required this.sentTo, this.isEmail = false});

  /// A phone number in E.164 form (+919876543210), or an email address when [isEmail].
  final String sentTo;
  final bool isEmail;

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  static const _codeLength = 6;
  // Matches the server's one-code-per-minute limit (supabase/config.toml, max_frequency).
  static const _resendWait = Duration(seconds: 60);

  final _codeController = TextEditingController();
  Timer? _resendTimer;
  int _secondsUntilResend = 0;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startResendCountdown();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsUntilResend = _resendWait.inSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsUntilResend--);
      if (_secondsUntilResend == 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    final code = _codeController.text;
    if (code.length != _codeLength || _verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final auth = ref.read(authServiceProvider);
      if (widget.isEmail) await ref.read(setupStatusProvider.notifier).expectAccountChoice();
      await (widget.isEmail
          ? auth.verifyEmailCode(email: widget.sentTo, code: code)
          : auth.verifyCode(phoneE164: widget.sentTo, code: code));
    } catch (error) {
      if (!mounted) return;
      _codeController.clear();
      setState(() => _error = friendlyErrorMessage(error, AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final auth = ref.read(authServiceProvider);
      await (widget.isEmail ? auth.sendEmailCode(widget.sentTo) : auth.sendCode(widget.sentTo));
      _startResendCountdown();
      messenger.showSnackBar(SnackBar(content: Text(l10n.codeSentAgain)));
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(l10n.codeTitle, style: textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(
              widget.isEmail ? l10n.emailCodeSentTo(widget.sentTo) : l10n.codeSentTo(readablePhone(widget.sentTo)),
              style: textTheme.bodyLarge?.copyWith(color: secondary),
            ),
            const SizedBox(height: Spacing.x6),
            TextField(
              controller: _codeController,
              autofocus: true,
              keyboardType: TextInputType.number,
              // Android and iOS fill the code from the SMS automatically.
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(_codeLength)],
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(letterSpacing: Spacing.x3),
              decoration: InputDecoration(labelText: l10n.codeLabel, errorText: _error, errorMaxLines: 3),
              onChanged: (code) {
                setState(() => _error = null);
                if (code.length == _codeLength) _verify();
              },
            ),
            const SizedBox(height: Spacing.x6),
            FilledButton(
              onPressed: _codeController.text.length == _codeLength && !_verifying ? _verify : null,
              child: _verifying ? const ButtonSpinner() : Text(l10n.continueButton),
            ),
            const SizedBox(height: Spacing.x4),
            TextButton(
              onPressed: _secondsUntilResend == 0 ? _resend : null,
              child: Text(_secondsUntilResend == 0 ? l10n.resendCode : l10n.resendIn(_secondsUntilResend)),
            ),
            TextButton(
              onPressed: () => context.pop(),
              child: Text(widget.isEmail ? l10n.changeEmail : l10n.changeNumber),
            ),
          ],
        ),
      ),
    );
  }
}
