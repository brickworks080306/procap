import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'event_logger.dart';
import 'router.dart';

/// Records where people tap, for the admins' tap heatmaps (ADR 0006): the screen's route pattern (such as
/// /home/people/:userId, never the id itself) and where the tap landed as a fraction of the screen. Nothing else: no
/// text, no images. Only in sampled sessions, and the logger checks consent before each batch.
class TapRecorder extends ConsumerStatefulWidget {
  const TapRecorder({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TapRecorder> createState() => _TapRecorderState();
}

class _TapRecorderState extends ConsumerState<TapRecorder> {
  /// Where each finger now on the screen touched down.
  final Map<int, Offset> _downAt = {};

  /// Records a tap: a finger lifted about where it touched down. Scrolls and swipes moved further and are skipped.
  void _recordIfTap(PointerUpEvent event) {
    final downAt = _downAt.remove(event.pointer);
    if (downAt == null || (event.position - downAt).distance > kTouchSlop) return;
    final taps = ref.read(tapLoggerProvider);
    if (taps == null) return;
    final size = MediaQuery.sizeOf(context);
    final screen = ref.read(routerProvider).routerDelegate.currentConfiguration.fullPath;
    // The server refuses a row without a route pattern, and a refused batch is dropped whole.
    if (size.isEmpty || !screen.startsWith('/')) return;
    taps.add({'screen': screen, 'x': _fraction(downAt.dx, size.width), 'y': _fraction(downAt.dy, size.height)});
  }

  @override
  Widget build(BuildContext context) {
    // Always the same widget, so a sign-in (which re-samples) never rebuilds the screens below.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _downAt[event.pointer] = event.position,
      onPointerUp: _recordIfTap,
      onPointerCancel: (event) => _downAt.remove(event.pointer),
      child: widget.child,
    );
  }
}

/// [position] along [length] as a fraction from 0 to 1, rounded to three places: finer than the heatmap's grid needs.
double _fraction(double position, double length) => ((position / length).clamp(0.0, 1.0) * 1000).round() / 1000;
