import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/line_icon.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../feed/post_card.dart';
import '../network/network_providers.dart';
import '../profile/profile_photo.dart';
import '../profile/profile_providers.dart';
import 'app_notification.dart';
import 'notifications_providers.dart';
import 'notifications_repository.dart';
import '../../core/widgets/load_more_footer.dart';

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
        textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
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
                Padding(
                  padding: const EdgeInsets.all(Spacing.x6),
                  child: Text(l10n.notificationsEmpty, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                ),
              ],
            ),
          AsyncValue(:final value?) => ListView.builder(
              padding: const EdgeInsets.only(bottom: Spacing.x8),
              itemCount: value.items.length + 2,
              itemBuilder: (context, index) => index == 0
                  ? const _FollowRequestsRow()
                  : index <= value.items.length
                  ? _NotificationRow(notification: value.items[index - 1])
                  : LoadMoreFooter(
                      hasMore: value.hasMore,
                      error: value.loadMoreError,
                      onLoadMore: ref.read(notificationsProvider.notifier).loadMore,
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

/// Opens Follow requests, shown only while someone is waiting, so the requests are there even with their
/// notification turned off.
class _FollowRequestsRow extends ConsumerWidget {
  const _FollowRequestsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only a private account has requests waiting (going public approves them), so others skip the fetch.
    if (ref.watch(myProfileProvider).value?.privateAccount != true) return const SizedBox.shrink();
    final waiting = ref.watch(followRequestsProvider).value?.items ?? const [];
    if (waiting.isEmpty) return const SizedBox.shrink();
    return ListTile(
      minVerticalPadding: Spacing.x3,
      leading: ProfileAvatar(photoPath: waiting.first.photoPath, radius: 24),
      title: Text(AppLocalizations.of(context).followRequests),
      subtitle: Text(waiting.first.fullName),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/home/notifications/follow-requests'),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final route = notification.route;
    return ListTile(
      tileColor: notification.readAt == null ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35) : null,
      minVerticalPadding: Spacing.x3,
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
      title: Text(notification.text(l10n)),
      subtitle: Text(postTimeLabel(notification.createdAt, DateTime.now(), l10n, Localizations.localeOf(context).toLanguageTag())),
      onTap: route == null ? null : () => context.push(route),
    );
  }
}
