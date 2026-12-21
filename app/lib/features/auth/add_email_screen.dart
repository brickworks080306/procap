import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'email_accounts_repository.dart';

/// Settings → Email: adds a Gmail to this account with a code sent to it, so this account can be opened by signing in
/// with that Gmail, even when the Gmail is not on this phone or already has another ProCap account (ADR 0020).
class AddEmailScreen extends ConsumerStatefulWidget {
  const AddEmailScreen({super.key});

  @override
  ConsumerState<AddEmailScreen> createState() => _AddEmailScreenState();
}

class _AddEmailScreenState extends ConsumerState<AddEmailScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _working = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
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
      if (mounted) setState(() => _error = friendlyErrorMessage(error, AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
    await ref.read(emailAccountsRepositoryProvider).sendLinkCode(_email.text.trim());
    if (mounted) setState(() => _codeSent = true);
  });

  Future<void> _confirm() => _run(() async {
    await ref.read(emailAccountsRepositoryProvider).confirmLink(email: _email.text.trim(), code: _code.text.trim());
    ref.invalidate(myLinkedEmailProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).emailAdded)));
    context.pop();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(l10n.addEmailTitle, style: textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(
              _codeSent ? l10n.emailCodeSent(_email.text.trim()) : l10n.addEmailSubtitle,
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: Spacing.x6),
            TextField(
              controller: _email,
              enabled: !_codeSent,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(labelText: l10n.emailLabel),
              onChanged: (_) => setState(() => _error = null),
            ),
            if (_codeSent) ...[
              const SizedBox(height: Spacing.x4),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                decoration: InputDecoration(labelText: l10n.codeLabel),
                onChanged: (_) => setState(() => _error = null),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Spacing.x3),
              Text(_error!, style: textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: Spacing.x6),
            if (!_codeSent)
              FilledButton(
                onPressed: _email.text.contains('@') && !_working ? _sendCode : null,
                child: _working ? const ButtonSpinner() : Text(l10n.getCode),
              )
            else ...[
              FilledButton(
                onPressed: _code.text.trim().length == 6 && !_working ? _confirm : null,
                child: _working ? const ButtonSpinner() : Text(l10n.addEmailButton),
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
