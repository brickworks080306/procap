import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'live_version_stub.dart' if (dart.library.js_interop) 'live_version_web.dart' as live;

/// How often an open app asks whether a new version is live.
const appUpdateCheckEvery = Duration(minutes: 3);

/// Away at least this long, the app switches to a new version on coming back. A shorter trip (copying a number from
/// WhatsApp) keeps the screen as it was, so nothing half-typed is lost.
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

/// Whether a newer version than the one running is live. The web app is replaced on every deploy, and people keep
/// it open for days, so it notices by itself: when opened, every few minutes, and on coming back to it.
final appUpdateProvider = NotifierProvider<AppUpdateController, bool>(AppUpdateController.new);

class AppUpdateController extends Notifier<bool> {
  String? _running;
  DateTime? _hiddenAt;

  @override
  bool build() {
    if (!ref.watch(appVersionSourceProvider).enabled) return false;
    final timer = Timer.periodic(appUpdateCheckEvery, (_) => check());
    final lifecycle = AppLifecycleListener(onHide: () => _hiddenAt = ref.read(appVersionSourceProvider).now(), onShow: _cameBack);
    ref.onDispose(() {
      timer.cancel();
      lifecycle.dispose();
    });
    Future.microtask(check);
    return false;
  }

  /// Asks the server; the first answer is the version running now.
  Future<void> check() async {
    final version = await ref.read(appVersionSourceProvider).liveVersion();
    if (version == null || !ref.mounted) return;
    _running ??= version;
    if (version != _running) state = true;
  }

  void update() => ref.read(appVersionSourceProvider).reload();

  Future<void> _cameBack() async {
    final away = _hiddenAt == null ? Duration.zero : ref.read(appVersionSourceProvider).now().difference(_hiddenAt!);
    await check();
    if (state && away >= appUpdateAwayFor) update();
  }
}

/// A small bar at the top while a new version waits: one tap to switch. Nothing reloads by itself while in use.
class AppUpdateBar extends ConsumerWidget {
  const AppUpdateBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(appUpdateProvider);
    if (!ready) return child;
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        child,
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(Spacing.x2),
              child: Material(
                color: colors.inverseSurface,
                borderRadius: BorderRadius.circular(Radii.card),
                elevation: 6,
                child: Padding(
                  padding: const EdgeInsets.only(left: Spacing.x4, right: Spacing.x1),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.system_update_alt, size: 18, color: colors.onInverseSurface),
                      const SizedBox(width: Spacing.x2),
                      Flexible(child: Text(l10n.appUpdateReady, style: TextStyle(color: colors.onInverseSurface))),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: colors.inversePrimary, minimumSize: const Size(48, 48)),
                        onPressed: ref.read(appUpdateProvider.notifier).update,
                        child: Text(l10n.appUpdateButton),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
