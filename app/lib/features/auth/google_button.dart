import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/setup_status.dart';
import 'auth_service.dart';

/// "or", then Continue with Google: Google signs in at once when the Gmail is already on the phone, and asks for its
/// own password and code when it is not. A new account then picks a username and password.
class GoogleButton extends ConsumerWidget {
  const GoogleButton({super.key, required this.onError});

  final ValueChanged<String> onError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x3),
              child: Text(l10n.orLabel, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: secondary)),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: Spacing.x4),
        OutlinedButton.icon(
          onPressed: () async {
            try {
              await ref.read(setupStatusProvider.notifier).expectAccountChoice();
              await ref.read(authServiceProvider).signInWithGoogle();
            } catch (error) {
              if (context.mounted) onError(friendlyErrorMessage(error, l10n));
            }
          },
          icon: const Icon(Icons.account_circle_outlined),
          label: Text(l10n.continueWithGoogle),
        ),
      ],
    );
  }
}
