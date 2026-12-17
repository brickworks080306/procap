import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../profile/person_screen.dart';
import '../profile/profile_view.dart';
import 'invite_repository.dart';

/// Opens the profile an invite link (`/u/<share code>`) points to, for someone already set up.
class InviteLinkScreen extends ConsumerWidget {
  const InviteLinkScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(personIdForInviteCodeProvider(code))) {
      AsyncData(value: final userId?) => PersonScreen(userId: userId),
      AsyncData() => _Message(text: l10n.profileNotFound),
      AsyncError(:final error) => _Message(text: friendlyErrorMessage(error, l10n)),
      _ => const Scaffold(
          body: Padding(padding: EdgeInsets.all(Spacing.x4), child: ProfileViewSkeleton()),
        ),
    };
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(padding: const EdgeInsets.all(Spacing.x4), child: Text(text, textAlign: TextAlign.center)),
        ),
      );
}
