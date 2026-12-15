import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../chat/chat_repository.dart';
import '../insights/insights_repository.dart';
import '../levels/person_level.dart';
import '../network/connect_button.dart';
import '../network/network_providers.dart';
import '../network/team_section.dart';
import 'profile_providers.dart';
import 'profile_tabs.dart';
import 'profile_view.dart';

/// Someone else's profile: the card, then the same Posts, Thoughts, Achievements and Team tabs as your own, with
/// what they chose to show and no editing. Connect and Message at the bottom, like Facebook's Add friend and Message.
class PersonScreen extends ConsumerWidget {
  const PersonScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(personProfileProvider(userId));
    final isMe = userId == ref.watch(authServiceProvider).currentUserId;
    if (!isMe) ref.watch(profileVisitProvider(userId));
    // The server already hides a private account's content; the lock only says why it is missing.
    final locked = !isMe && ref.watch(canSeeContentProvider(userId)).value == false;
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: profile.value != null && !isMe
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x4),
                child: Row(
                  children: [
                    Expanded(child: ConnectButton(personId: userId)),
                    const SizedBox(width: Spacing.x2),
                    Expanded(child: _MessageButton(userId: userId)),
                  ],
                ),
              ),
            )
          : null,
      body: switch (profile) {
        AsyncData(value: final profile?) => CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, 0),
                sliver: SliverList.list(
                  children: [
                    ProfileView(
                      profile: profile,
                      level: ref.watch(personLevelProvider(userId)).value,
                      follows: ref.watch(followCountsProvider(userId)).value,
                      listsOpen: !locked,
                    ),
                    if (!isMe) ...[
                      const SizedBox(height: Spacing.x4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FollowButton(personId: userId),
                      ),
                    ],
                    if (locked) ...[
                      const SizedBox(height: Spacing.x6),
                      _PrivateNote(),
                      const SizedBox(height: Spacing.x6),
                      // Separate from a private account's lock: each person chooses who sees their team.
                      TeamSection(profile: profile, isMine: isMe),
                    ],
                  ],
                ),
              ),
              if (!locked) ProfileTabs(profile: profile, isMine: isMe),
            ],
          ),
        AsyncData() => Center(child: Text(l10n.profileNotFound)),
        AsyncError(:final error) => Center(child: Text(friendlyErrorMessage(error, l10n))),
        _ => ListView(padding: const EdgeInsets.all(Spacing.x6), children: const [ProfileViewSkeleton()]),
      },
    );
  }
}

/// Instead of the portfolio, on a private account the reader cannot see yet.
class _PrivateNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Icon(Icons.lock_outline, size: 40, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: Spacing.x2),
          Text(AppLocalizations.of(context).privateProfileLocked, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
        ],
      );
}

/// Opens the chat with this person (creating it the first time).
class _MessageButton extends ConsumerStatefulWidget {
  const _MessageButton({required this.userId});

  final String userId;

  @override
  ConsumerState<_MessageButton> createState() => _MessageButtonState();
}

class _MessageButtonState extends ConsumerState<_MessageButton> {
  bool _opening = false;

  Future<void> _openChat() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _opening = true);
    try {
      final conversationId = await ref.read(chatRepositoryProvider).startDirectChat(widget.userId);
      if (mounted) await context.push('/chats/$conversationId');
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: _opening ? null : _openChat,
        icon: _opening ? const ButtonSpinner() : const Icon(Icons.chat_bubble_outline),
        label: Text(AppLocalizations.of(context).messageButton),
      );
}
