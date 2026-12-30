import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'procap_wordmark.dart';

/// The opening moment: PROCAP in the middle, ProCap's parts circling it and merging into the name, then the name
/// flying to where the first screen shows it (the top of the login page, or the top bar's corner when signed in).
/// The app builds and loads underneath the whole time, so the intro costs as little waiting as possible. A tap skips
/// it; phones set to reduce motion never see it.
class ProcapIntro extends StatefulWidget {
  const ProcapIntro({super.key, required this.child});

  final Widget child;

  static const duration = Duration(milliseconds: 2800);

  /// When the parts stop circling and start spiralling into the name.
  static const mergeStart = 0.55;

  /// How many times the parts have gone round the name at [t]: one full, easy round before they merge, then a
  /// quicker half turn as they spiral in.
  @visibleForTesting
  static double orbitTurnsAt(double t) =>
      _phase(t, 0, mergeStart, Curves.easeInOutSine) + 0.5 * _phase(t, mergeStart, _mergeEnd, Curves.easeIn);

  /// True while the intro still covers the screen: the screen's own wordmark stays hidden until the flying one lands.
  static bool hidesWordmark(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_IntroScope>()?.hidesWordmark ?? false;

  @override
  State<ProcapIntro> createState() => _ProcapIntroState();
}

/// When the name starts flying to its place; the circling and merging happen before.
const _flyStart = 0.78;
const _mergeEnd = 0.75;

const _parts = [
  (Icons.school_rounded, procapViolet, procapNavyGlow),
  (Icons.workspace_premium_rounded, procapAmber, procapCoral),
  (Icons.emoji_events_rounded, procapAmber, procapMint),
  (Icons.sports_esports_rounded, procapCoral, procapViolet),
  (Icons.groups_rounded, procapMint, procapNavyGlow),
  (Icons.chat_bubble_rounded, procapNavyGlow, procapMint),
  (Icons.apartment_rounded, procapViolet, procapCoral),
  (Icons.play_circle_rounded, procapCoral, procapAmber),
];

class _ProcapIntroState extends State<ProcapIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: ProcapIntro.duration)
    ..addListener(_findTargetOnce)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _done = true);
    });
  final _appKey = GlobalKey();
  bool _started = false;
  bool _done = false;
  bool _looked = false;
  Rect? _target;

  /// The screen's wordmark takes its line height from the screen's text style; the flying name copies it to match.
  double? _targetLineHeight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _done = true;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _skip() {
    if (_controller.value >= _flyStart) return;
    _controller
      ..value = _flyStart
      ..forward();
  }

  // The first screen has settled by the time the name flies, so its wordmark's place is looked up then, once.
  void _findTargetOnce() {
    if (_looked || _controller.value < _flyStart) return;
    _looked = true;
    void visit(Element element) {
      if (element.widget is ProcapWordmark) {
        final found = _paragraphIn(element);
        if (found != null) {
          // The last one found belongs to the top screen.
          _target = found.$1;
          _targetLineHeight = found.$2;
        }
        return;
      }
      element.visitChildElements(visit);
    }

    (_appKey.currentContext as Element?)?.visitChildElements(visit);
  }

  static (Rect, double?)? _paragraphIn(Element wordmark) {
    RenderParagraph? paragraph;
    void visit(Element element) {
      final object = element.renderObject;
      if (object is RenderParagraph) {
        paragraph = object;
        return;
      }
      element.visitChildElements(visit);
    }

    wordmark.visitChildElements(visit);
    final found = paragraph;
    if (found == null || !found.attached || !found.hasSize) return null;
    return (MatrixUtils.transformRect(found.getTransformTo(null), Offset.zero & found.size), found.text.style?.height);
  }

  @override
  Widget build(BuildContext context) {
    return _IntroScope(
      hidesWordmark: !_done,
      child: Stack(
        children: [
          KeyedSubtree(key: _appKey, child: widget.child),
          if (!_done)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _skip,
                child: ExcludeSemantics(
                  child: AnimatedBuilder(animation: _controller, builder: (context, _) => _frame(context, _controller.value)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _frame(BuildContext context, double t) {
    final night = darkTheme.colorScheme;
    final size = MediaQuery.sizeOf(context);
    final center = size.center(Offset.zero);
    final appear = _phase(t, 0, 0.12, Curves.easeOutCubic);
    final merge = _phase(t, ProcapIntro.mergeStart, _mergeEnd, Curves.easeInCubic);
    final fly = _phase(t, _flyStart, 1, Curves.easeInOutCubic);
    final reveal = _phase(t, 0.84, 1, Curves.easeOut);
    final orbit = math.min(size.width, size.height) * 0.36 * (1 - merge);

    final name = AppLocalizations.of(context).appName.toUpperCase();
    final color = Color.lerp(night.onSurface, Theme.of(context).colorScheme.onSurface, fly)!;
    final style = TextStyle(fontFamily: 'Audiowide', fontSize: 28, letterSpacing: 0.9, height: _targetLineHeight, color: color);
    final natural = (TextPainter(text: TextSpan(text: name, style: style), textDirection: Directionality.of(context))..layout()).size;
    final grow = 1.7 * (0.85 + 0.15 * appear);
    final start = Rect.fromCenter(center: center, width: natural.width * grow, height: natural.height * grow);
    final end = _target ?? start.shift(Offset(0, -center.dy - start.height));
    // A soft flash as the parts land in the name.
    final glow = math.sin(math.pi * _phase(t, 0.7, 0.88, Curves.linear));

    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: 1 - reveal,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(radius: 0.9, colors: [night.surface, night.surfaceContainerLowest]),
              ),
            ),
          ),
        ),
        for (var i = 0; i < _parts.length; i++)
          _tile(i, t, center, orbit, merge, night),
        Positioned.fromRect(
          rect: Rect.lerp(start, end, fly)!,
          child: FittedBox(
            // Plain text outside any Material would get the debug underline.
            child: Material(
              type: MaterialType.transparency,
              child: Text(
              name,
                style: style.copyWith(shadows: [Shadow(color: procapNavyGlow.withValues(alpha: 0.9 * glow), blurRadius: 24)]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tile(int i, double t, Offset center, double orbit, double merge, ColorScheme night) {
    final (icon, from, to) = _parts[i];
    final angle = (i / _parts.length + ProcapIntro.orbitTurnsAt(t)) * 2 * math.pi;
    final side = 84 * (1 - 0.7 * merge);
    final opacity = _phase(t, i * 0.012, 0.1 + i * 0.012, Curves.easeOut) * (1 - merge);
    final spot = center + Offset(math.cos(angle) * orbit, math.sin(angle) * orbit * 1.2);
    return Positioned(
      left: spot.dx - side / 2,
      top: spot.dy - side / 2,
      width: side,
      height: side,
      child: Opacity(
        opacity: opacity,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY(math.cos(angle) * 0.5)
            ..rotateX(math.sin(angle) * 0.3),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(side * 0.3),
              gradient: SweepGradient(colors: [procapNavyGlow, procapViolet, night.onSurface, from, procapNavyGlow]),
              boxShadow: [
                BoxShadow(color: from.withValues(alpha: 0.55), blurRadius: 22, spreadRadius: 1),
                BoxShadow(color: procapNavyGlow.withValues(alpha: 0.35), blurRadius: 40),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(side * 0.3 - 2),
                  color: night.surfaceContainerLowest,
                ),
                child: Center(
                  child: ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(colors: [from, to]).createShader(bounds),
                    child: Icon(icon, size: side * 0.56, color: night.onSurface),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How far [t] is through the part of the intro from [begin] to [end], eased.
double _phase(double t, double begin, double end, Curve curve) => curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));

class _IntroScope extends InheritedWidget {
  const _IntroScope({required this.hidesWordmark, required super.child});

  final bool hidesWordmark;

  @override
  bool updateShouldNotify(_IntroScope oldWidget) => hidesWordmark != oldWidget.hidesWordmark;
}
