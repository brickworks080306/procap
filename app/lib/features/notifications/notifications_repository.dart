import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_notification.dart';
import '../../core/time_cursor.dart';

final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) => NotificationsRepository(Supabase.instance.client));

/// A short first screen, then Show more.
const notificationsPageSize = 8;

/// Older notifications stay stored but are no longer shown.
const notificationsShownFor = Duration(days: 30);

/// The oldest time a notification is shown at, as of [now].
DateTime notificationsSince(DateTime now) => now.toUtc().subtract(notificationsShownFor);


/// The badge shows up to this many, then "99+".
const maxUnreadCounted = 100;

/// The reader's notifications and their settings. Notifications are written only by the server (notify()).
class NotificationsRepository {
  NotificationsRepository(this._client);

  final SupabaseClient _client;

  /// Newest first, [notificationsPageSize] at a time, older than [after], from the last [notificationsShownFor].
  Future<List<AppNotification>> fetchPage({AppNotification? after}) async {
    final query = _client.from('notifications').select(AppNotification.columns).gte('created_at', _since);
    final rows = await query.pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: notificationsPageSize);
    return rows.map(AppNotification.fromRow).toList();
  }

  /// How many shown ones are unread, up to [maxUnreadCounted].
  Future<int> unreadCount() async => (await _client
          .from('notifications')
          .select('id')
          .gte('created_at', _since)
          .isFilter('read_at', null)
          .limit(maxUnreadCounted))
      .length;

  /// Calls [onChange] whenever the server signals a new notification for [userId], and each time the live
  /// connection starts or comes back (to catch what arrived while it was down). Returns a function that stops it.
  VoidCallback listenForNew(String userId, VoidCallback onChange) {
    final channel = _client.channel('user:$userId', opts: const RealtimeChannelConfig(private: true));
    channel.onBroadcast(event: 'notification', callback: (_) => onChange()).subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) onChange();
    });
    return () => _client.removeChannel(channel);
  }

  String get _since => notificationsSince(DateTime.now()).toIso8601String();

  Future<void> markAllRead() =>
      _client.from('notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()}).isFilter('read_at', null);

  /// Kinds the reader turned off or back on; missing kinds are on.
  Future<Map<String, bool>> settings() async {
    final rows = await _client.from('notification_settings').select('kind, enabled');
    return {for (final row in rows) row['kind'] as String: row['enabled'] as bool};
  }

  /// [kindCode] is a [NotificationKind] code or one of the chat push switches ([ChatPushSwitch]).
  Future<void> setEnabled(String kindCode, bool enabled) async {
    try {
      await _client.from('notification_settings').insert({'kind': kindCode, 'enabled': enabled});
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow; // Set before: change it (only enabled may be updated).
      await _client.from('notification_settings').update({'enabled': enabled}).eq('kind', kindCode);
    }
  }
}
