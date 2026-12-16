import 'package:procap/features/notifications/app_notification.dart';
import 'package:procap/features/notifications/notifications_repository.dart';

/// Notifications in memory, for tests.
class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({List<AppNotification>? notifications}) : notifications = notifications ?? [];

  List<AppNotification> notifications;
  final Map<String, bool> savedSettings = {};

  @override
  Future<List<AppNotification>> fetchPage({AppNotification? after}) async {
    final start = after == null ? 0 : notifications.indexOf(after) + 1;
    return notifications.skip(start).take(notificationsPageSize).toList();
  }

  @override
  Future<int> unreadCount() async => notifications.where((notification) => notification.readAt == null).length;

  @override
  Future<void> markAllRead() async => notifications = [
        for (final notification in notifications)
          AppNotification(
            id: notification.id,
            kindCode: notification.kindCode,
            createdAt: notification.createdAt,
            actorId: notification.actorId,
            actorName: notification.actorName,
            subjectId: notification.subjectId,
            readAt: notification.readAt ?? DateTime.now(),
          ),
      ];

  @override
  Future<Map<String, bool>> settings() async => {...savedSettings};

  @override
  Future<void> setEnabled(String kindCode, bool enabled) async => savedSettings[kindCode] = enabled;
}

AppNotification sampleNotification(int id, String kind, {String actorName = 'Ravi Meena', String? subjectId, int minutesAgo = 0}) =>
    AppNotification(
      id: id,
      kindCode: kind,
      createdAt: DateTime.now().toUtc().subtract(Duration(minutes: minutesAgo)),
      actorId: 'b0000000-0000-0000-0000-000000000002',
      actorName: actorName,
      subjectId: subjectId,
    );
