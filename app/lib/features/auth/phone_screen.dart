import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';
import 'phone_number.dart';

/// Step 1 of sign-in: the person types their mobile number and asks for a code, or continues with Google.
/// With [confirmingPhone], an account made with Google adds its number instead (one phone, one account).
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key, this.confirmingPhone = false});

  final bool confirmingPhone;

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _phoneController = TextEditingController();
  bool _sending = false;
  String? _error;

  String? get _phoneE164 => toIndianMobileE164(_phoneController.text);

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final phone = _phoneE164;
    if (phone == null || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final auth = ref.read(authServiceProvider);
      if (widget.confirmingPhone) {
        await auth.sendPhoneCheckCode(phone);
      } else {
        await auth.sendCode(phone);
      }
      if (mounted) context.push(widget.confirmingPhone ? '/confirm-phone/code' : '/login/code', extra: phone);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    setState(() => _error = null);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, AppLocalizations.of(context)));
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
            const SizedBox(height: Spacing.x8),
            Text(widget.confirmingPhone ? l10n.confirmPhoneTitle : l10n.loginTitle, style: textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(
              widget.confirmingPhone ? l10n.confirmPhoneSubtitle : l10n.loginSubtitle,
              style: textTheme.bodyLarge?.copyWith(color: secondary),
            ),
            const SizedBox(height: Spacing.x6),
            TextField(
              controller: _phoneController,
              autofocus: true,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              inputFormatters: const [IndianMobileInputFormatter()],
              style: textTheme.headlineSmall,
              decoration: InputDecoration(labelText: l10n.phoneLabel, prefixText: '+91  ', errorText: _error, errorMaxLines: 4),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _sendCode(),
            ),
            const SizedBox(height: Spacing.x6),
            FilledButton(
              onPressed: _phoneE164 == null || _sending ? null : _sendCode,
              child: _sending ? const ButtonSpinner() : Text(l10n.getCode),
            ),
            if (widget.confirmingPhone) ...[
              const SizedBox(height: Spacing.x4),
              TextButton.icon(
                onPressed: () => ref.read(authServiceProvider).signOut(),
                icon: const Icon(Icons.logout),
                label: Text(l10n.signOut),
              ),
            ] else ...[
              const SizedBox(height: Spacing.x6),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.x3),
                    child: Text(l10n.orLabel, style: textTheme.bodyMedium?.copyWith(color: secondary)),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: Spacing.x6),
              OutlinedButton.icon(
                onPressed: _continueWithGoogle,
                icon: const Icon(Icons.account_circle_outlined),
                label: Text(l10n.continueWithGoogle),
              ),
              const SizedBox(height: Spacing.x3),
              Text(l10n.googleHint, textAlign: TextAlign.center, style: textTheme.bodySmall?.copyWith(color: secondary)),
            ],
          ],
        ),
      ),
    );
  }
}
