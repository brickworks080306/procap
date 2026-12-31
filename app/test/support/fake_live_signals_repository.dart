import 'package:flutter/foundation.dart';
import 'package:procap/core/live_signals.dart';

/// The person's live channel in memory, for tests: [notifyNew] and [messageNew] play the server's signals.
class FakeLiveSignalsRepository implements LiveSignalsRepository {
  /// Who is listening, by user id.
  final Map<String, ({VoidCallback onNotification, VoidCallback onChat})> listeners = {};

  void notifyNew() {
    for (final listener in listeners.values) {
      listener.onNotification();
    }
  }

  void messageNew() {
    for (final listener in listeners.values) {
      listener.onChat();
    }
  }

  @override
  VoidCallback listen(String userId, {required VoidCallback onNotification, required VoidCallback onChat}) {
    listeners[userId] = (onNotification: onNotification, onChat: onChat);
    return () => listeners.remove(userId);
  }
}
