import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/paged_list.dart';
import '../auth/auth_service.dart';
import 'app_notification.dart';
import 'notifications_repository.dart';

/// The bell's badge. Refreshed live when a notification arrives (see liveSignalsProvider), when the Home
/// feed is pulled down and when the list is opened.
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(authChangesProvider);
  return ref.watch(notificationsRepositoryProvider).unreadCount();
});

final notificationSettingsProvider =
    FutureProvider.autoDispose<Map<String, bool>>((ref) => ref.watch(notificationsRepositoryProvider).settings());

final notificationsProvider =
    AsyncNotifierProvider.autoDispose<NotificationsController, PagedList<AppNotification>>(NotificationsController.new);

/// The notifications list, newest first. Opening it marks everything read (the bell badge clears), like Facebook.
class NotificationsController extends PagedListController<AppNotification> {
  @override
  int get pageSize => notificationsPageSize;

  @override
  Future<List<AppNotification>> fetchPage(AppNotification? after) =>
      ref.read(notificationsRepositoryProvider).fetchPage(after: after);

  @override
  Future<PagedList<AppNotification>> build() async {
    final firstPage = await super.build();
    // Shown as unread this time (highlighted); read from now on. Best effort.
    ref.read(notificationsRepositoryProvider).markAllRead().then((_) {
      if (ref.mounted) ref.invalidate(unreadNotificationsProvider);
    }, onError: (Object _) {});
    return firstPage;
  }
}
