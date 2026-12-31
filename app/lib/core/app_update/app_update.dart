import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'live_version_stub.dart' if (dart.library.js_interop) 'live_version_web.dart' as live;

/// Away at least this long, the app switches to a new version on coming back, without asking, like Instagram. A
/// shorter trip (copying a number from WhatsApp) keeps the screen as it was, so nothing half-typed is lost.
const appUpdateAwayFor = Duration(minutes: 1);

/// Where the live version comes from and how the app reloads; replaced in tests.
class AppVersionSource {
  const AppVersionSource();

  /// Only the web app is replaced in place; phone apps update through the stores.
  bool get enabled => kIsWeb;

  Future<String?> liveVersion() => live.liveVersion();

  void reload() => live.reloadApp();

  DateTime now() => DateTime.now();
}

final appVersionSourceProvider = Provider<AppVersionSource>((ref) => const AppVersionSource());

/// Keeps the web app on the newest version without asking. The web app is replaced on every deploy and people keep
/// it open for days: opening it always loads the newest version, and coming back to it after a while switches to a
/// newer one if there is one. Nothing reloads while it is in use.
final appUpdateProvider = Provider<void>((ref) {
  final source = ref.watch(appVersionSourceProvider);
  if (!source.enabled) return;
  String? running;
  DateTime? hiddenAt;
  // The first answer is the version running now.
  Future<void> remember() async => running ??= await source.liveVersion();
  Future<void> cameBack() async {
    final away = hiddenAt == null ? Duration.zero : source.now().difference(hiddenAt!);
    if (away < appUpdateAwayFor) return;
    final live = await source.liveVersion();
    if (running == null) {
      running = live;
    } else if (live != null && live != running) {
      source.reload();
    }
  }

  final lifecycle = AppLifecycleListener(onHide: () => hiddenAt = source.now(), onShow: cameBack);
  ref.onDispose(lifecycle.dispose);
  unawaited(remember());
});
