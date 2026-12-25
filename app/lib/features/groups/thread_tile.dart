import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../feed/post_card.dart';
import 'community_group.dart';
import 'groups_providers.dart';
import 'groups_repository.dart';

/// Upvote with its count, like Reddit's arrow; the count shows at once and goes back if saving fails.
class UpvoteButton extends ConsumerWidget {
  const UpvoteButton({super.key, required this.thread});

  final GroupThread thread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Semantics(
      selected: thread.upvotedByMe,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 36),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.x3),
          shape: StadiumBorder(side: BorderSide(color: theme.colorScheme.outlineVariant)),
          backgroundColor: thread.upvotedByMe ? theme.colorScheme.primaryContainer : null,
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        onPressed: () => ref.read(groupThreadsProvider(thread.groupId).notifier).toggleUpvote(thread).catchError((Object error) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
        }),
        icon: Icon(thread.upvotedByMe ? Icons.thumb_up : Icons.thumb_up_outlined, size: 18, color: thread.upvotedByMe ? theme.colorScheme.primary : null),
        label: Text(l10n.upvoteCount(thread.upvoteCount)),
      ),
    );
  }
}

/// A thread in a group's list: title, who started it and when, upvotes and replies; tap to open.
/// Admins get a Remove button.
class ThreadTile extends ConsumerWidget {
  const ThreadTile({super.key, required this.thread, required this.isAdmin});

  final GroupThread thread;
  final bool isAdmin;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(groupsRepositoryProvider).removeThread(thread.id);
      ref.invalidate(groupThreadsProvider(thread.groupId));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final when = postTimeLabel(thread.createdAt, DateTime.now(), l10n, Localizations.localeOf(context).toLanguageTag());
    final colors = ProcapColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x3 - 1),
      child: Material(
        color: colors.tile,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card + 1)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/profile/groups/${thread.groupId}/threads/${thread.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x3 + 2, Spacing.x3, Spacing.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(thread.title, style: theme.textTheme.titleMedium?.copyWith(fontSize: 16.5, height: 1.3, color: colors.onTile)),
                const SizedBox(height: Spacing.x1),
                Text('${thread.authorName} · $when', style: TextStyle(fontFamily: procapMono, fontSize: 12, color: colors.onTileMuted)),
                const SizedBox(height: Spacing.x1),
                // Wraps instead of overflowing on small screens and in larger text sizes.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Spacing.x2,
                  children: [
                    UpvoteButton(thread: thread),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.mode_comment_outlined, size: 18, color: colors.onTileMuted),
                        const SizedBox(width: Spacing.x1),
                        Text(l10n.replyCount(thread.replyCount), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.onTile)),
                      ],
                    ),
                    if (isAdmin)
                      TextButton(
                        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                        onPressed: () => _remove(context, ref),
                        child: Text(l10n.removeFromGroup),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
