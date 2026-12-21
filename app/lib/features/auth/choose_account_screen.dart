import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/setup_status.dart';
import '../profile/profile_photo.dart';
import 'auth_service.dart';
import 'email_accounts_repository.dart';

final _accountsProvider =
    FutureProvider.autoDispose<List<EmailAccount>>((ref) => ref.watch(emailAccountsRepositoryProvider).myAccounts());

/// After signing in with a Gmail that has several ProCap accounts, the person picks which to open, as on Instagram.
class ChooseAccountScreen extends ConsumerStatefulWidget {
  const ChooseAccountScreen({super.key});

  @override
  ConsumerState<ChooseAccountScreen> createState() => _ChooseAccountScreenState();
}

class _ChooseAccountScreenState extends ConsumerState<ChooseAccountScreen> {
  /// The account being opened, so its row shows a spinner and the others wait.
  String? _opening;

  Future<void> _open(String accountId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final setup = ref.read(setupStatusProvider.notifier);
    setState(() => _opening = accountId);
    try {
      if (accountId != ref.read(authServiceProvider).currentUserId) {
        await ref.read(emailAccountsRepositoryProvider).openAccount(accountId);
      }
      await setup.accountChosen();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final myId = ref.watch(authServiceProvider).currentUserId ?? '';
    final accounts = ref.watch(_accountsProvider);
    final list = accounts.value ?? const <EmailAccount>[];
    // A Gmail signed in for the first time has no ProCap account of its own yet: it may still make one, up to 3.
    final canMakeNew = accounts.hasValue && list.length < 3 && list.every((account) => account.userId != myId);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(l10n.chooseAccountTitle, style: textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(l10n.chooseAccountSubtitle, style: textTheme.bodyLarge),
            const SizedBox(height: Spacing.x6),
            if (accounts.hasError)
              TextButton(onPressed: () => ref.invalidate(_accountsProvider), child: Text(l10n.tryAgain))
            else if (!accounts.hasValue)
              const Center(child: CircularProgressIndicator())
            else
              for (final account in list)
                Card(
                  child: ListTile(
                    minTileHeight: 64,
                    leading: PersonSquare(name: account.fullName, photoPath: account.avatarPath, size: 44, round: true),
                    title: Text(account.fullName),
                    subtitle: account.username == null ? null : Text('@${account.username}'),
                    trailing: _opening == account.userId
                        ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.chevron_right),
                    onTap: _opening == null ? () => _open(account.userId) : null,
                  ),
                ),
            if (canMakeNew) ...[
              const SizedBox(height: Spacing.x4),
              OutlinedButton.icon(
                onPressed: _opening == null ? () => _open(myId) : null,
                icon: const Icon(Icons.person_add_alt),
                label: Text(l10n.chooseAccountNew),
              ),
            ],
            const SizedBox(height: Spacing.x4),
            TextButton.icon(
              onPressed: _opening == null ? () => ref.read(authServiceProvider).signOut() : null,
              icon: const Icon(Icons.logout),
              label: Text(l10n.signOut),
            ),
          ],
        ),
      ),
    );
  }
}
