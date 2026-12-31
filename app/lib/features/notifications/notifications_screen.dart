import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bold_name_text.dart';
import '../../core/widgets/line_icon.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../chat/group_invites.dart';
import '../feed/comment_like_button.dart';
import '../feed/post_card.dart';
import '../network/network_providers.dart';
import '../profile/profile_photo.dart';
import '../profile/profile_providers.dart';
import 'app_notification.dart';
import 'notification_reply.dart';
import 'notifications_providers.dart';
import 'notifications_repository.dart';
import '../../core/widgets/empty_state.dart';

/// The bell on Home: opens the notifications, with a count of unread ones, like Facebook's.
class NotificationsBell extends ConsumerWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider).value ?? 0;
    return IconButton(
      tooltip: AppLocalizations.of(context).notifications,
      onPressed: () => context.push('/home/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: procapIce,
        textColor: procapNavy,
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700),
        label: Text(unread >= maxUnreadCounted ? '99+' : '$unread'),
        child: const LineIcon(LineIcons.bell),
      ),
    );
  }
}

/// Notifications, newest first; new ones highlighted; tap one to open what it is about.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notifications)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(notificationsProvider.future).then((_) {}, onError: (_) {}),
        child: switch (ref.watch(notificationsProvider)) {
          AsyncValue(:final value?) when value.items.isEmpty => ListView(
              children: [
                const _FollowRequestsRow(),
                EmptyState(icon: Icons.notifications_none_rounded, text: l10n.notificationsEmpty),
              ],
            ),
          AsyncValue(:final value?) => ListView.builder(
              // Clear of the floating menu, which the shell lays over the body.
              padding: EdgeInsets.only(bottom: Spacing.x8 + MediaQuery.paddingOf(context).bottom),
              itemCount: value.items.length + 2,
              itemBuilder: (context, index) => index == 0
                  ? const _FollowRequestsRow()
                  : index <= value.items.length
                  ? _NotificationRow(notification: value.items[index - 1])
                  : _ShowMore(
                      hasMore: value.hasMore,
                      error: value.loadMoreError,
                      onPressed: ref.read(notificationsProvider.notifier).loadMore,
                    ),
            ),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge),
                TextButton(onPressed: () => ref.invalidate(notificationsProvider), child: Text(l10n.tryAgain)),
              ],
            ),
          _ => const SkeletonList(),
        },
      ),
    );
  }
}

/// Follow requests at the top, like Instagram's: always there for a private account (the only kind that gets
/// requests), with how many are waiting, so the requests are found even with their notification turned off.
class _FollowRequestsRow extends ConsumerWidget {
  const _FollowRequestsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Going public approves every request, so public accounts skip the fetch and the row.
    if (ref.watch(myProfileProvider).value?.privateAccount != true) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final requests = ref.watch(followRequestsProvider).value;
    final waiting = requests?.items ?? const [];
    final count = waiting.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x2),
      child: Material(
        borderRadius: BorderRadius.circular(Radii.card),
        clipBehavior: Clip.antiAlias,
        elevation: 6,
        shadowColor: procapIce.withValues(alpha: 0.45),
        child: Ink(
          // A soft ice wash with a light sheen at the top, so the card stands out from the rows below.
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(procapIce.withValues(alpha: 0.30), theme.colorScheme.surface),
                Color.alphaBlend(procapIce.withValues(alpha: 0.10), theme.colorScheme.surface),
              ],
            ),
          ),
          child: ListTile(
          minVerticalPadding: Spacing.x3,
          leading: waiting.isEmpty
              ? CircleAvatar(
                  radius: 24,
                  backgroundColor: procapIce,
                  child: const Icon(Icons.person_add_alt_1_outlined, color: procapNavy),
                )
              : ProfileAvatar(photoPath: waiting.first.photoPath, radius: 24),
          title: Text(l10n.followRequests, style: theme.textTheme.titleMedium),
          subtitle: Text(switch (count) {
            0 => l10n.followRequestsEmpty,
            1 => waiting.first.fullName,
            _ => l10n.followRequestsFrom(waiting.first.fullName, (requests?.hasMore ?? false) ? '${count - 1}+' : '${count - 1}'),
          }),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (count > 0)
                Badge(
                  backgroundColor: procapIce,
                  textColor: procapNavy,
                  label: Text((requests?.hasMore ?? false) ? '$count+' : '$count'),
                ),
              const Icon(Icons.chevron_right),
            ],
          ),
          onTap: () => context.push('/home/notifications/follow-requests'),
        ),
        ),
      ),
    );
  }
}

/// The end of the list: a Show more button instead of loading on scroll, so the screen stays short.
class _ShowMore extends StatelessWidget {
  const _ShowMore({required this.hasMore, required this.error, required this.onPressed});

  final bool hasMore;
  final Object? error;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!hasMore && error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(Spacing.x4),
      child: Column(
        children: [
          if (error case final error?)
            Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: onPressed,
            child: Text(error == null ? l10n.showMore : l10n.tryAgain),
          ),
        ],
      ),
    );
  }
}

class _NotificationRow extends ConsumerWidget {
  const _NotificationRow({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final route = notification.route;
    final comment = notification.comment;
    final pendingInvites = {...?ref.watch(groupInvitesProvider).value?.items.map((invite) => invite.conversationId)};
    return ListTile(
      tileColor: notification.readAt == null ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35) : null,
      minVerticalPadding: Spacing.x3,
      titleAlignment: ListTileTitleAlignment.top,
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          ProfileAvatar(photoPath: notification.actorPhotoPath, radius: 24),
          Positioned(
            right: -4,
            bottom: -4,
            child: CircleAvatar(
              radius: 11,
              backgroundColor: theme.colorScheme.primary,
              child: Icon(notification.kind?.icon ?? Icons.notifications_outlined, size: 13, color: theme.colorScheme.onPrimary),
            ),
          ),
        ],
      ),
      title: BoldNameText(text: notification.text(l10n), name: notification.actorName ?? ''),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Their words in a bubble, like a chat message, so they read apart from the notification itself.
          if (comment != null)
            Container(
              margin: const EdgeInsets.only(top: Spacing.x2),
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x2),
              decoration: BoxDecoration(
                // The comment bubbles' colour (comment_tile.dart), which stands out from the page in both modes.
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(Radii.inner),
                  topRight: Radius.circular(Radii.card),
                  bottomLeft: Radius.circular(Radii.card),
                  bottomRight: Radius.circular(Radii.card),
                ),
              ),
              child: Text(
                comment.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface),
              ),
            ),
          // Wraps on narrow screens and with long Hindi words instead of running off the edge.
          Wrap(
            spacing: Spacing.x2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                postTimeLabel(notification.createdAt, DateTime.now(), l10n, Localizations.localeOf(context).toLanguageTag()),
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              // Their comment can be answered right here; a like on the reader's own comment has nothing to answer.
              if (comment != null && notification.subjectId != null && notification.kind != NotificationKind.commentLiked)
                TextButton(
                  style: inlineTextButtonStyle,
                  onPressed: () => replyFromNotification(context,
                      postId: notification.subjectId!, comment: comment, name: notification.actorName ?? l10n.someone),
                  child: Text(l10n.reply),
                ),
            ],
          ),
          // Answered right here while the invite still waits, like Facebook's group invites.
          if (notification.kind == NotificationKind.groupInvite && pendingInvites.contains(notification.subjectId))
            Padding(
              padding: const EdgeInsets.only(top: Spacing.x2),
              child: GroupInviteButtons(key: ValueKey(notification.subjectId), conversationId: notification.subjectId!),
            ),
        ],
      ),
      // Someone else's comment can be liked right here; a like on the reader's own comment cannot.
      trailing: comment != null && notification.kind != NotificationKind.commentLiked
          ? CommentLikeButton(key: ValueKey(comment.id), commentId: comment.id, liked: comment.likedByMe, count: comment.likeCount)
          : null,
      onTap: route == null ? null : () => context.push(route),
    );
  }
}
