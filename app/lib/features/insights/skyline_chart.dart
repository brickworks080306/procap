import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Each day's number as a tower in a city at night: the taller the tower, the higher the number. A day with nothing is
/// an empty plot, and the best day carries a red roof light. Touch or slide across to pick a day; screen readers hear
/// [label] instead of the picture.
class SkylineChart extends StatelessWidget {
  const SkylineChart({super.key, required this.values, required this.chosen, required this.onChosen, required this.label});

  final List<int> values;

  /// The day whose tower is lit up, if any.
  final int? chosen;
  final ValueChanged<int> onChosen;
  final String label;

  static const height = 190.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: LayoutBuilder(
        builder: (context, box) {
          void choose(Offset at) {
            if (values.isEmpty) return;
            onChosen((at.dx / box.maxWidth * values.length).floor().clamp(0, values.length - 1));
          }

          return GestureDetector(
            excludeFromSemantics: true,
            onTapDown: (touch) => choose(touch.localPosition),
            onHorizontalDragUpdate: (touch) => choose(touch.localPosition),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(Object.hashAll(values)),
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, built, _) =>
                  CustomPaint(size: Size(box.maxWidth, height), painter: _SkylinePainter(values, chosen, built)),
            ),
          );
        },
      ),
    );
  }
}

class _SkylinePainter extends CustomPainter {
  _SkylinePainter(this.values, this.chosen, this.built);

  final List<int> values;
  final int? chosen;

  /// How far the towers have risen, 0 to 1.
  final double built;

  static const _reflection = 36.0;
  static const _roofRoom = 20.0;

  /// A day with 1 or 2 is a low building, not the tallest in town.
  static const _lowestScale = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = size.height - _reflection;
    _paintGlow(canvas, size, ground);
    if (values.isEmpty) return;

    final recorder = ui.PictureRecorder();
    _paintTowers(Canvas(recorder), size.width, ground);
    final towers = recorder.endRecording();

    // The same towers, upside down and blurred, on the wet ground in front.
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, ground, size.width, size.height))
      ..saveLayer(
        Rect.fromLTRB(0, ground, size.width, size.height),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 1.2, sigmaY: 2.4),
      )
      ..save()
      ..translate(0, ground * 1.6)
      ..scale(1, -0.6)
      ..drawPicture(towers)
      ..restore()
      ..drawRect(
        Rect.fromLTRB(0, ground, size.width, size.height),
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(Offset(0, ground), Offset(0, size.height), [Colors.black, Colors.transparent]),
      )
      ..restore()
      ..restore()
      ..drawPicture(towers)
      ..drawLine(
        Offset(0, ground),
        Offset(size.width, ground),
        Paint()
          ..strokeWidth = 1
          ..shader = ui.Gradient.linear(
            Offset(0, ground),
            Offset(size.width, ground),
            [Colors.transparent, procapWindowLight.withValues(alpha: 0.55), Colors.transparent],
            const [0, 0.5, 1],
          ),
      );
    towers.dispose();
  }

  /// City light in the haze along the horizon.
  void _paintGlow(Canvas canvas, Size size, double ground) {
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.width, ground));
    for (final (color, radius) in [(procapNavyGlow.withValues(alpha: 0.5), 0.62), (procapAmber.withValues(alpha: 0.2), 0.42)]) {
      canvas
        ..save()
        ..translate(size.width / 2, ground)
        ..scale(1, 0.34)
        ..drawCircle(
          Offset.zero,
          size.width * radius,
          Paint()..shader = ui.Gradient.radial(Offset.zero, size.width * radius, [color, color.withValues(alpha: 0)]),
        )
        ..restore();
    }
    canvas.restore();
  }

  void _paintTowers(Canvas canvas, double width, double ground) {
    final highest = values.reduce(math.max);
    final best = highest > 0 ? values.indexOf(highest) : null;
    final slot = width / values.length;
    final towerWidth = slot * (values.length <= 7 ? 0.64 : 0.76);
    for (var day = 0; day < values.length; day++) {
      // They rise one after another, from the left.
      final rise = (built * 1.5 - day / values.length * 0.5).clamp(0.0, 1.0);
      final height = math.max(0, values[day]) / math.max(_lowestScale, highest) * (ground - _roofRoom) * rise;
      final left = slot * day + (slot - towerWidth) / 2;
      if (height < 3) {
        _paintPlot(canvas, Rect.fromLTWH(left, ground - 3, towerWidth, 3), day == chosen);
      } else {
        _paintTower(canvas, Rect.fromLTRB(left, ground - height, left + towerWidth, ground), day);
        if (day == best && rise == 1) _paintRoofLight(canvas, Offset(left + towerWidth * 0.42, ground - height));
      }
    }
  }

  void _paintPlot(Canvas canvas, Rect plot, bool lit) => canvas.drawRect(
        plot,
        Paint()..color = (lit ? procapWindowLight : procapCardLabel).withValues(alpha: lit ? 0.9 : 0.28),
      );

  void _paintTower(Canvas canvas, Rect tower, int day) {
    final lit = day == chosen;
    final side = math.min(8.0, tower.width * 0.22);
    // Every third tall tower narrows near the top, as real ones do; its roof still marks the number.
    final stepped = day % 3 == 1 && tower.height > 60 && tower.width > 14;
    final blocks = stepped
        ? [
            Rect.fromLTRB(tower.left + tower.width * 0.14, tower.top, tower.right - tower.width * 0.14, tower.top + tower.height * 0.24),
            Rect.fromLTRB(tower.left, tower.top + tower.height * 0.24, tower.right, tower.bottom),
          ]
        : [tower];
    for (final block in blocks) {
      final front = Rect.fromLTRB(block.left, block.top, block.right - side, block.bottom);
      canvas
        // Glass: it catches the sky at the top and the street's haze at the foot.
        ..drawRect(
          front,
          Paint()
            ..shader = ui.Gradient.linear(
              front.topLeft,
              front.bottomRight,
              lit
                  ? const [Color(0xFF6E8BD0), Color(0xFF2B4488), Color(0xFF3A4C80)]
                  : const [Color(0xFF3C5596), Color(0xFF182753), Color(0xFF26355F)],
              const [0, 0.55, 1],
            ),
        )
        ..drawRect(
          Rect.fromLTRB(front.right, block.top + side * 0.35, block.right, block.bottom),
          Paint()
            ..shader = ui.Gradient.linear(block.topRight, block.bottomRight, const [Color(0xFF111D42), Color(0xFF0A1330)]),
        )
        ..drawLine(front.topLeft, front.topRight, Paint()..color = procapIce.withValues(alpha: lit ? 1 : 0.55));
      _paintWindows(canvas, front, day, lit);
    }
  }

  /// Small lit and dark windows. Which ones are lit looks random but is the same every time it is drawn.
  void _paintWindows(Canvas canvas, Rect front, int day, bool lit) {
    final across = front.width > 16 ? 4.6 : 3.4;
    const down = 6.0;
    final columns = ((front.width - 2) / across).floor();
    if (columns < 1) return;
    final inset = (front.width - columns * across) / 2 + across / 2;
    final byBrightness = [<double>[], <double>[], <double>[]];
    for (var floor = 0; front.top + 6 + floor * down < front.bottom - 5; floor++) {
      final y = front.top + 6 + floor * down;
      // Some whole floors are still at work.
      final busy = _chance(day, floor, 97) < 0.2;
      for (var column = 0; column < columns; column++) {
        final chance = _chance(day, floor, column);
        final brightness = chance < (busy ? 0.8 : 0.26) ? 2 : (chance < 0.6 ? 1 : 0);
        final x = front.left + inset + column * across;
        byBrightness[brightness].addAll([x, y, x, y + 3]);
      }
    }
    final paint = Paint()..strokeWidth = across * 0.5;
    for (final (brightness, color) in [
      procapCardLabel.withValues(alpha: 0.14),
      procapWindowLight.withValues(alpha: lit ? 0.6 : 0.3),
      procapWindowLight.withValues(alpha: lit ? 1 : 0.85),
    ].indexed) {
      canvas.drawRawPoints(ui.PointMode.lines, Float32List.fromList(byBrightness[brightness]), paint..color = color);
    }
  }

  static double _chance(int a, int b, int c) => math.Random(a * 7919 + b * 104729 + c * 1299709).nextDouble();

  void _paintRoofLight(Canvas canvas, Offset roof) {
    final top = roof.translate(0, -11);
    canvas
      ..drawLine(roof, top, Paint()..color = procapIce.withValues(alpha: 0.8))
      ..drawCircle(
        top,
        6,
        Paint()
          ..color = likeRed.withValues(alpha: 0.7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawCircle(top, 1.8, Paint()..color = likeRed);
  }

  @override
  bool shouldRepaint(_SkylinePainter old) => old.built != built || old.chosen != chosen || old.values != values;
}
