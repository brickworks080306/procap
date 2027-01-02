import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/file_sharer.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../auth/email_accounts_repository.dart';
import '../auth/login_repository.dart';
import '../business/business_repository.dart';
import '../business/business_screen.dart';
import '../verification/verification_repository.dart';
import '../verification/verification_screen.dart';
import 'profile_repository.dart';

/// Settings, opened from the profile, in groups: account, appearance, notifications and privacy.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    final verification = ref.watch(latestVerificationProvider).value;
    final business = ref.watch(latestBusinessApplicationProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsHeading)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x8),
        children: [
          _Group(title: l10n.settingsAccount, rows: [
            _Row(icon: Icons.edit_outlined, title: l10n.editProfile, onTap: () => context.push('/profile/edit')),
            ListTile(
              leading: Icon(verification?.status == VerificationStatus.approved ? Icons.verified : Icons.verified_outlined),
              title: Text(l10n.getVerified),
              subtitle: Text(verificationStatusLine(verification, l10n)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile/verify'),
            ),
            ListTile(
              leading: const Icon(Icons.business_outlined),
              title: Text(l10n.businessAccount),
              subtitle: Text(businessStatusLine(business, l10n)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile/business'),
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email),
              title: Text(l10n.usernameLabel),
              subtitle: switch (ref.watch(usernameProvider(ref.read(authServiceProvider).currentUserId ?? '')).value) {
                final name? => Text('@$name'),
                null => null,
              },
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile/username'),
            ),
            _Row(icon: Icons.lock_outline, title: l10n.passwordLabel, onTap: () => context.push('/profile/password')),
            ListTile(
              leading: const Icon(Icons.mail_outline),
              title: Text(l10n.emailLabel),
              subtitle: Text(ref.watch(myLinkedEmailProvider).value ?? l10n.addEmailTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile/email'),
            ),
            if (ref.read(authServiceProvider).hasGoogle)
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(l10n.googleConnected),
                trailing: const Icon(Icons.check_circle_outline),
              )
            else
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(l10n.connectGoogle),
                subtitle: Text(l10n.connectGoogleHint),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _connectGoogle(context, ref),
              ),
            _Row(icon: Icons.people_alt_outlined, title: l10n.myNetwork, onTap: () => context.push('/profile/network')),
            _Row(icon: Icons.forum_outlined, title: l10n.groups, onTap: () => context.push('/profile/groups')),
            _Row(icon: Icons.campaign_outlined, title: l10n.myBoosts, onTap: () => context.push('/profile/boosts')),
            _Row(icon: Icons.archive_outlined, title: l10n.archive, onTap: () => context.push('/profile/archive')),
          ]),
          _Group(title: l10n.appearance, rows: [
            _Row(icon: Icons.dark_mode_outlined, title: l10n.appearance, onTap: () => context.push('/profile/appearance')),
          ]),
          _Group(title: l10n.notifications, rows: [
            _Row(icon: Icons.notifications_outlined, title: l10n.notifications, onTap: () => context.push('/profile/notifications')),
          ]),
          _Group(title: l10n.settingsPrivacy, rows: [
            _Row(icon: Icons.shield_outlined, title: l10n.privacyChoices, onTap: () => context.push('/profile/privacy')),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: Text(l10n.downloadMyData),
              onTap: () => _downloadMyData(context, ref),
            ),
          ]),
          _Group(rows: [
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l10n.signOut),
              onTap: () => ref.read(authServiceProvider).signOut(),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: error),
              title: Text(l10n.deleteAccount, style: TextStyle(color: error)),
              onTap: () => context.push('/profile/delete-account'),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Opens Google's page to connect it to this account; the app comes back with Google connected.
Future<void> _connectGoogle(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(authServiceProvider).connectGoogle();
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
  }
}

/// One settings card with its small heading.
class _Group extends StatelessWidget {
  const _Group({this.title, required this.rows});

  final String? title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title case final title?)
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.x2, 0, Spacing.x2, Spacing.x2),
              child: Text(title, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
          Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: Column(children: rows)),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      ListTile(leading: Icon(icon), title: Text(title), trailing: const Icon(Icons.chevron_right), onTap: onTap);
}

/// Gets everything the person has given ProCap as a JSON file and opens the share sheet to save or send it.
Future<void> _downloadMyData(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final json = await ref.read(profileRepositoryProvider).exportMyData();
    await ref.read(fileSharerProvider).share(
          bytes: Uint8List.fromList(utf8.encode(json)),
          fileName: 'procap-my-data.json',
          mimeType: 'application/json',
          text: l10n.dataExportMessage,
        );
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
  }
}
