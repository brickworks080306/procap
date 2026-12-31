import 'package:flutter/foundation.dart';
import 'package:procap/features/notifications/app_notification.dart';
import 'package:procap/features/notifications/notifications_repository.dart';

/// Notifications in memory, for tests.
class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({List<AppNotification>? notifications}) : notifications = notifications ?? [];

  List<AppNotification> notifications;
  final Map<String, bool> savedSettings = {};

  @override
  Future<List<AppNotification>> fetchPage({AppNotification? after}) async {
    final shown = _shown;
    final start = after == null ? 0 : shown.indexWhere((notification) => notification.id == after.id) + 1;
    return shown.skip(start).take(notificationsPageSize).toList();
  }

  @override
  Future<int> unreadCount() async => _shown.where((notification) => notification.readAt == null).length;

  List<AppNotification> get _shown {
    final since = notificationsSince(DateTime.now());
    return [for (final notification in notifications) if (!notification.createdAt.isBefore(since)) notification];
  }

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
            comment: notification.comment,
            readAt: notification.readAt ?? DateTime.now(),
          ),
      ];

  /// Who is listening live, and to what; [signalNew] plays the server's signal.
  final Map<String, VoidCallback> listeners = {};

  void signalNew(AppNotification notification) {
    notifications = [notification, ...notifications];
    for (final onChange in listeners.values) {
      onChange();
    }
  }

  @override
  VoidCallback listenForNew(String userId, VoidCallback onChange) {
    listeners[userId] = onChange;
    return () => listeners.remove(userId);
  }

  @override
  Future<Map<String, bool>> settings() async => {...savedSettings};

  @override
  Future<void> setEnabled(String kindCode, bool enabled) async => savedSettings[kindCode] = enabled;
}

AppNotification sampleNotification(int id, String kind,
        {String actorName = 'Ravi Meena', String? subjectId, NotifiedComment? comment, int minutesAgo = 0}) =>
    AppNotification(
      id: id,
      kindCode: kind,
      createdAt: DateTime.now().toUtc().subtract(Duration(minutes: minutesAgo)),
      actorId: 'b0000000-0000-0000-0000-000000000002',
      actorName: actorName,
      subjectId: subjectId,
      comment: comment,
    );
