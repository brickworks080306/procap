import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router.dart';
import '../../core/theme/app_theme.dart';
import 'push_notifications.dart';

/// How long a banner stays before it slides away on its own.
const inAppPushShownFor = Duration(seconds: 5);

/// The push shown as a banner at the top of the app right now, if any.
final inAppPushProvider = NotifierProvider<InAppPushController, ForegroundPush?>(InAppPushController.new);

class InAppPushController extends Notifier<ForegroundPush?> {
  Timer? _hide;

  @override
  ForegroundPush? build() {
    ref.onDispose(() => _hide?.cancel());
    return null;
  }

  /// Shows [push] for a few seconds, unless the person is already on the screen it is about (like WhatsApp in a chat).
  void show(ForegroundPush push) {
    if (ref.read(routerProvider).state.uri.path == push.route) return;
    _hide?.cancel();
    state = push;
    _hide = Timer(inAppPushShownFor, dismiss);
  }

  void dismiss() {
    _hide?.cancel();
    state = null;
  }

  void open() {
    final push = state;
    dismiss();
    if (push != null) ref.read(routerProvider).push(push.route);
  }
}

/// A push that arrives while the app is open drops in at the top, like WhatsApp: tap to open it, swipe up to dismiss.
class InAppPushBanner extends ConsumerWidget {
  const InAppPushBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final push = ref.watch(inAppPushProvider);
    if (push == null) return child;
    final controller = ref.read(inAppPushProvider.notifier);
    final theme = Theme.of(context);
    return Stack(
      children: [
        child,
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Dismissible(
                key: ObjectKey(push),
                direction: DismissDirection.up,
                onDismissed: (_) => controller.dismiss(),
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.x2),
                  child: Semantics(
                    liveRegion: true,
                    child: Material(
                      color: theme.colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(Radii.card),
                      elevation: 6,
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        minTileHeight: 64,
                        leading: Icon(Icons.notifications_active_outlined, color: theme.colorScheme.primary),
                        title: Text(push.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        subtitle: Text(push.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: controller.open,
                      ),
                    ),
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
