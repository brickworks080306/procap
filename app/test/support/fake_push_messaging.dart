import 'dart:async';

import 'package:procap/features/notifications/push_notifications.dart';

/// The phone's push service: hands out [token], opens [initial] at start, and [opened] carries taps on pushes.
class FakePushMessaging implements PushMessaging {
  FakePushMessaging({this.token = 'fake-push-token-0123456789', this.initial});

  final String? token;
  final String? initial;
  final opened = StreamController<String>.broadcast();
  final arrived = StreamController<ForegroundPush>.broadcast();

  /// Tokens the app saved for the signed-in person, in order.
  final List<String> savedTokens = [];
  int enabled = 0;
  int forgotten = 0;

  @override
  Future<String?> enable() async {
    enabled++;
    return token;
  }

  @override
  Future<String?> initialRoute() async => initial;

  @override
  Stream<String> get openedRoutes => opened.stream;

  @override
  Stream<ForegroundPush> get foreground => arrived.stream;

  @override
  Future<void> forget() async => forgotten++;
}

class FakePushTokens implements PushTokens {
  FakePushTokens(this._push);

  final FakePushMessaging _push;

  @override
  Future<void> save(String token) async => _push.savedTokens.add(token);
}
