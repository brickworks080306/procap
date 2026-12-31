import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/auth_service.dart';
import '../features/chat/chats_controller.dart';
import '../features/notifications/notifications_providers.dart';

final liveSignalsRepositoryProvider = Provider<LiveSignalsRepository>((ref) => LiveSignalsRepository(Supabase.instance.client));

/// The signed-in person's own private channel, on which the server says "new notification" or "new message"
/// (the signals carry nothing else; only that person may join it).
class LiveSignalsRepository {
  LiveSignalsRepository(this._client);

  final SupabaseClient _client;

  /// Calls [onNotification] or [onChat] on each signal, and both each time the connection starts or comes back (to
  /// catch what arrived while it was down). Returns a function that stops listening.
  VoidCallback listen(String userId, {required VoidCallback onNotification, required VoidCallback onChat}) {
    final channel = _client.channel('user:$userId', opts: const RealtimeChannelConfig(private: true));
    channel
        .onBroadcast(event: 'notification', callback: (_) => onNotification())
        .onBroadcast(event: 'chat', callback: (_) => onChat())
        .subscribe((status, error) {
      if (status != RealtimeSubscribeStatus.subscribed) return;
      onNotification();
      onChat();
    });
    return () => _client.removeChannel(channel);
  }
}

/// While watched (by the top bar and the chat list), keeps the bell's and Messages' numbers and the chat list up to
/// date as things arrive, like Facebook and WhatsApp.
final liveSignalsProvider = Provider.autoDispose<void>((ref) {
  final userId = ref.watch(authChangesProvider).value ?? ref.watch(authServiceProvider).currentUserId;
  if (userId == null) return;
  void notificationsChanged() => ref.invalidate(unreadNotificationsProvider);
  void chatsChanged() {
    ref.invalidate(unreadChatsProvider);
    // Offline or failing is fine here: the list on screen stays, and pull-to-refresh says why.
    if (ref.read(chatsProvider.exists)) ref.read(chatsProvider.notifier).refresh().catchError((Object _) {});
  }

  final stop = ref.watch(liveSignalsRepositoryProvider).listen(userId, onNotification: notificationsChanged, onChat: chatsChanged);
  ref.onDispose(stop);
  // Coming back to the app or the browser tab: a phone or browser may have paused the connection meanwhile.
  final lifecycle = AppLifecycleListener(onResume: () {
    notificationsChanged();
    chatsChanged();
  });
  ref.onDispose(lifecycle.dispose);
});
