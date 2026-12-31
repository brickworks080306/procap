import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/router.dart';
import '../auth/auth_service.dart';
import '../chat/chats_controller.dart';
import 'in_app_push.dart';
import 'notifications_providers.dart';

// Firebase settings, set at build time like the Supabase ones (see README). Without them the app runs with in-app
// notifications only.
const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const _androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
const _webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
const _vapidKey = String.fromEnvironment('FIREBASE_VAPID_KEY');

/// A push that arrived while the app was open and on screen.
typedef ForegroundPush = ({String title, String body, String route});

/// The phone's push service, behind an interface so tests use a fake.
abstract interface class PushMessaging {
  /// Asks to show notifications (once; the phone remembers the answer) and returns this install's push token, or
  /// null when the person said no or the browser cannot do push.
  Future<String?> enable();

  /// The screen a push opened the app with, if it was opened by tapping one.
  Future<String?> initialRoute();

  /// Screens to open when a push is tapped while the app runs in the background.
  Stream<String> get openedRoutes;

  /// Pushes that arrive while the app is open and on screen: the phone and the browser show nothing for these, so
  /// the app shows its own banner.
  Stream<ForegroundPush> get foreground;

  /// Signing out: this install's token stops working, so the last account's pushes stop arriving.
  Future<void> forget();
}

class FirebasePushMessaging implements PushMessaging {
  bool _enabled = false;

  // Firebase starts once, on first use, whichever method comes first: every call to it waits for this.
  late final Future<FirebaseApp> _started = Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: _apiKey,
      projectId: _projectId,
      messagingSenderId: _senderId,
      appId: kIsWeb ? _webAppId : _androidAppId,
    ),
  );

  Future<FirebaseMessaging> get _messaging async {
    await _started;
    return FirebaseMessaging.instance;
  }

  @override
  Future<String?> enable() async {
    final messaging = await _messaging;
    if (!await messaging.isSupported()) return null;
    final permission = await messaging.requestPermission();
    if (permission.authorizationStatus == AuthorizationStatus.denied) return null;
    _enabled = true;
    // The browser's push helper needs the same settings; it reads them from its address.
    final worker = 'firebase-messaging-sw.js?${Uri(queryParameters: {
      'apiKey': _apiKey,
      'projectId': _projectId,
      'messagingSenderId': _senderId,
      'appId': _webAppId,
    }).query}';
    // Firebase's newer register() hands out an installation id that needs direct-send by id, which is off by default
    // on Android and not what send-push sends to; the classic token works on Android and the web alike.
    // ignore: deprecated_member_use
    return messaging.getToken(vapidKey: kIsWeb ? _vapidKey : null, serviceWorkerScriptPath: kIsWeb ? worker : null);
  }

  @override
  Future<String?> initialRoute() async => (await (await _messaging).getInitialMessage())?.data['route'] as String?;

  @override
  Stream<String> get openedRoutes =>
      FirebaseMessaging.onMessageOpenedApp.map((message) => message.data['route']).where((route) => route is String).cast();

  @override
  Stream<ForegroundPush> get foreground async* {
    await _started;
    yield* FirebaseMessaging.onMessage.map((message) => (
          title: message.notification?.title ?? '',
          body: message.notification?.body ?? '',
          route: message.data['route'] as String? ?? '',
        ));
  }

  @override
  Future<void> forget() async {
    // The classic token's pair to getToken() above.
    // ignore: deprecated_member_use
    if (_enabled) await (await _messaging).deleteToken();
    _enabled = false;
  }
}

final pushMessagingProvider = Provider<PushMessaging?>((ref) => _apiKey.isEmpty ? null : FirebasePushMessaging());

final pushTokensProvider = Provider<PushTokens>((ref) => PushTokens(Supabase.instance.client));

/// Saves this install's push token for the signed-in person (the server keeps their 10 newest).
class PushTokens {
  PushTokens(this._client);

  final SupabaseClient _client;

  Future<void> save(String token) => _client.rpc('register_push_token', params: {
        'push_token': token,
        'device_platform': kIsWeb ? 'web' : (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android'),
      });
}

/// Only paths inside the app, so a push can never send the app elsewhere.
bool isAppRoute(String route) => route.startsWith('/') && !route.startsWith('//');

/// Started by the home screen once setup is done: turns push on for the signed-in person and opens the screen a
/// tapped push points to. On sign-out it stops this install's pushes. Push is a nice-to-have: any failure leaves the
/// app working with in-app notifications.
final pushSetupProvider = FutureProvider<void>((ref) async {
  ref.watch(authChangesProvider);
  final messaging = ref.watch(pushMessagingProvider);
  if (messaging == null) return;
  try {
    if (ref.read(authServiceProvider).currentUserId == null) {
      await messaging.forget();
      return;
    }
    void open(String route) {
      if (isAppRoute(route)) ref.read(routerProvider).push(route);
    }

    final opened = messaging.openedRoutes.listen(open);
    ref.onDispose(opened.cancel);
    final shown = messaging.foreground.listen((push) {
      ref.invalidate(unreadNotificationsProvider);
      ref.invalidate(unreadChatsProvider);
      if (isAppRoute(push.route)) ref.read(inAppPushProvider.notifier).show(push);
    });
    ref.onDispose(shown.cancel);
    final first = await messaging.initialRoute();
    if (first != null) open(first);
    final token = await messaging.enable();
    if (token != null) await ref.read(pushTokensProvider).save(token);
  } on Exception catch (error) {
    // Nothing for the person to do: the bell still shows everything. Developer builds print the reason; released apps
    // print only its type, so no server message ends up in the phone's log.
    debugPrint('Push setup stopped: ${kDebugMode ? error : error.runtimeType}');
  }
});
