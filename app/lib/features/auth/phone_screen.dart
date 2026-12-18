import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';
import 'phone_number.dart';

/// Logging in with a code: the person types the mobile number their account was made with and gets a code by SMS.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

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
      await ref.read(authServiceProvider).sendCode(phone);
      if (mounted) context.push('/login/phone/code', extra: phone);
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
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(l10n.loginTitle, style: textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(l10n.loginSubtitle, style: textTheme.bodyLarge?.copyWith(color: secondary)),
            const SizedBox(height: Spacing.x6),
            TextField(
              controller: _phoneController,
              autofocus: true,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              inputFormatters: const [IndianMobileInputFormatter()],
              style: textTheme.headlineSmall,
              decoration: InputDecoration(
                labelText: l10n.phoneLabel,
                prefixText: '+91  ',
                errorText: _error,
                errorMaxLines: 4,
              ),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _sendCode(),
            ),
            const SizedBox(height: Spacing.x6),
            FilledButton(
              onPressed: _phoneE164 == null || _sending ? null : _sendCode,
              child: _sending ? const ButtonSpinner() : Text(l10n.getCode),
            ),
          ],
        ),
      ),
    );
  }
}
