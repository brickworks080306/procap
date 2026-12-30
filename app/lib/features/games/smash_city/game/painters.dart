import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'buildings.dart';
import 'effects.dart';
import 'models.dart';

/// Geometry of a single hole cell, shared by painters, hit-testing and effects.
class CellGeom {
  final double w, h;
  CellGeom(this.w, this.h);
  double get cx => w / 2;
  double get holeCy => h * 0.80;
  double get rx => w * 0.405;
  double get ry => h * 0.105;
  double get bw => w * 0.64;
  double get bh => h * 0.70;
  Offset get buildingCenter => Offset(cx, holeCy - bh * 0.45);

  /// Rect (cell-local) where the current item can be hit.
  Rect hitRect(Hole hole) {
    final travel = bh + ry * 0.9;
    final top = holeCy + ry * 0.9 - travel * hole.pop;
    final round = hole.showsBomb || hole.kind == ItemKind.clock;
    final itemTop = round ? (top + bh - itemHeight(bw)) : top;
    return Rect.fromLTRB(cx - bw * 0.62, itemTop - bh * 0.06, cx + bw * 0.62, holeCy + ry * 1.5);
  }
}

class HoleCellPainter extends CustomPainter {
  final Hole hole;
  HoleCellPainter(this.hole, Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final g = CellGeom(size.width, size.height);
    final holeRect = Rect.fromCenter(center: Offset(g.cx, g.holeCy), width: g.rx * 2, height: g.ry * 2);

    // Soft rim: pale lime ring with a gentle shadow.
    final rim = Rect.fromCenter(center: Offset(g.cx, g.holeCy + g.ry * 0.14), width: g.rx * 2.34, height: g.ry * 3.0);
    canvas.drawOval(
      rim.shift(Offset(0, g.ry * 0.45)),
      Paint()
        ..color = const Color(0xFF3F7A3A).withValues(alpha: 0.28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, g.ry * 0.55),
    );
    canvas.drawOval(
      rim,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9F5BC), Color(0xFFB4E08F), Color(0xFF93CC70)],
        ).createShader(rim),
    );
    canvas.drawArc(
      rim.deflate(1.5),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.65),
    );

    // Hole interior (warm soil).
    canvas.drawOval(
      holeRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E2820), Color(0xFF6B4A3A)],
        ).createShader(holeRect),
    );

    // Bomb warning glow on the ground.
    if (hole.active && hole.showsBomb && hole.glow) {
      final p = (math.sin(hole.age * 9) * 0.5 + 0.5);
      final glow = Rect.fromCenter(center: Offset(g.cx, g.holeCy), width: g.rx * 3.2, height: g.ry * 5.5);
      canvas.drawOval(
        glow,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFF6B6B).withValues(alpha: 0.35 + 0.25 * p),
            const Color(0x00FF6B6B),
          ]).createShader(glow),
      );
    }

    // Item clipped by the hole's front lip.
    final gone = hole.state == HoleState.smashed &&
        ((hole.kind == ItemKind.bomb && hole.smashT > 0.05) || (hole.kind == ItemKind.clock && hole.smashT > 0.28));
    if (hole.active && hole.pop > 0.02 && !gone) {
      canvas.save();
      final clip = Path()
        ..addRect(Rect.fromLTRB(-size.width, -size.height, size.width * 2, g.holeCy))
        ..addOval(holeRect);
      canvas.clipPath(clip);
      final travel = g.bh + g.ry * 0.9;
      final top = g.holeCy + g.ry * 0.9 - travel * hole.pop;
      final shakeX = hole.hitShake > 0 ? math.sin(hole.hitShake * 90) * g.bw * 0.05 : 0.0;
      canvas.translate(g.cx - g.bw / 2 + shakeX, top);
      final bs = Size(g.bw, g.bh);
      final golden = hole.kind == ItemKind.golden;
      switch (hole.kind) {
        case ItemKind.bomb:
          if (!hole.showsBomb) {
            drawBuilding(canvas, bs, hole.type, hole.crackSeed, time: hole.age, tell: true);
          } else {
            final k = hole.disguised ? Curves.easeOutBack.transform(((hole.age - hole.revealAt) / 0.28).clamp(0.0, 1.0)) : 1.0;
            canvas.save();
            canvas.translate(bs.width / 2, bs.height);
            canvas.scale(0.55 + 0.45 * k);
            canvas.translate(-bs.width / 2, -bs.height);
            drawBomb(canvas, bs, hole.age);
            canvas.restore();
          }
          break;
        case ItemKind.clock:
          if (hole.state == HoleState.smashed) {
            canvas.save();
            final k = (1 + hole.smashT * 2.2);
            canvas.translate(bs.width / 2, bs.height - itemHeight(bs.width) / 2);
            canvas.scale(k);
            canvas.translate(-bs.width / 2, -(bs.height - itemHeight(bs.width) / 2));
            drawClock(canvas, bs, hole.age);
            canvas.restore();
          } else {
            drawClock(canvas, bs, hole.age);
          }
          break;
        default:
          if (hole.state == HoleState.smashed) {
            drawBrokenBuilding(canvas, bs, hole.type, hole.crackSeed, hole.tilt, hole.smashT, golden: golden);
          } else {
            drawBuilding(canvas, bs, hole.type, hole.crackSeed,
                golden: golden, armor: hole.kind == ItemKind.armored ? (hole.hp > 1 ? 2 : 1) : 0, time: hole.age);
          }
      }
      canvas.restore();
    }

    // Front lip.
    final lipRect = holeRect.inflate(g.ry * 0.1);
    canvas.drawArc(
      lipRect,
      0.04,
      math.pi - 0.08,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = g.ry * 0.62
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC8EDA6), Color(0xFF9AD176)],
        ).createShader(lipRect),
    );
    canvas.drawArc(
      lipRect.shift(Offset(0, -g.ry * 0.18)),
      0.3,
      math.pi - 0.6,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant HoleCellPainter old) => old.hole != hole;
}

/// Soft pastel sky: drifting clouds, sun glow and faint rounded skyline.
class BackgroundPainter extends CustomPainter {
  final double t;
  BackgroundPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = AppColors.bgGradient.createShader(rect));

    // Soft ice glow, top right.
    final m = size.longestSide;
    final glow = Offset(size.width * 0.9, size.height * 0.05);
    canvas.drawCircle(
      glow,
      m * 0.45,
      Paint()..shader = RadialGradient(colors: [AppColors.ice.withValues(alpha: 0.14), AppColors.ice.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: glow, radius: m * 0.45)),
    );

    // Slowly drifting survey contour lines.
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.ice.withValues(alpha: 0.06);
    final centre = Offset(size.width * 0.2, size.height * 0.75);
    for (var i = 1; i <= 9; i++) {
      final r = m * 0.09 * i + math.sin(t * 0.05 + i) * 6;
      canvas.drawOval(Rect.fromCenter(center: centre, width: r * 2.4, height: r * 1.6), line);
    }

    // Faint skyline.
    _skyline(canvas, size, 0.88, AppColors.ice, 11, 0.10, 0.05);
    _skyline(canvas, size, 0.95, AppColors.iceDeep, 23, 0.07, 0.07);
  }

  void _skyline(Canvas canvas, Size size, double baseFrac, Color color, int seed, double maxH, double alpha) {
    final rnd = math.Random(seed);
    final base = size.height * baseFrac;
    var x = -10.0;
    final p = Paint()..color = color.withValues(alpha: alpha);
    while (x < size.width) {
      final w = size.width * (0.04 + rnd.nextDouble() * 0.05);
      final h = size.height * (0.02 + rnd.nextDouble() * maxH);
      canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(x, base - h, w, size.height - base + h), topLeft: Radius.circular(w * 0.3), topRight: Radius.circular(w * 0.3)), p);
      x += w + 3;
    }
  }

  @override
  bool shouldRepaint(covariant BackgroundPainter old) => old.t != t;
}

class EffectsPainter extends CustomPainter {
  final Effects fx;
  EffectsPainter(this.fx) : super(repaint: fx);

  @override
  void paint(Canvas canvas, Size size) {
    for (final r in fx.rings) {
      final k = r.t / r.life;
      canvas.drawCircle(
        Offset(r.x, r.y),
        r.maxR * Curves.easeOut.transform(k),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.width * (1 - k)
          ..color = r.color.withValues(alpha: (1 - k).clamp(0.0, 1.0)),
      );
    }
    for (final p in fx.particles) {
      final k = (p.t / p.life).clamp(0.0, 1.0);
      final alpha = p.kind == ParticleKind.dust ? 0.7 * (1 - k) : (1 - k * k);
      final paint = Paint()..color = p.color.withValues(alpha: alpha.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rot);
      switch (p.kind) {
        case ParticleKind.chunk:
          final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.75), Radius.circular(p.size * 0.22));
          canvas.drawRRect(r, paint);
          canvas.drawRRect(r.deflate(p.size * 0.12), Paint()..color = Colors.white.withValues(alpha: 0.25 * alpha.clamp(0.0, 1.0)));
          break;
        case ParticleKind.shard:
          canvas.drawPath(
            Path()
              ..moveTo(0, -p.size * 0.7)
              ..lineTo(p.size * 0.5, p.size * 0.5)
              ..lineTo(-p.size * 0.5, p.size * 0.35)
              ..close(),
            paint,
          );
          break;
        case ParticleKind.dust:
          canvas.drawCircle(Offset.zero, p.size * (0.6 + k * 1.2), paint);
          break;
        case ParticleKind.confetti:
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size * 1.3, height: p.size * 0.7), Radius.circular(p.size * 0.2)), paint);
          break;
        case ParticleKind.spark:
          final s = p.size * (1 - k * 0.6);
          canvas.drawPath(
            Path()
              ..moveTo(0, -s)
              ..quadraticBezierTo(0, 0, s, 0)
              ..quadraticBezierTo(0, 0, 0, s)
              ..quadraticBezierTo(0, 0, -s, 0)
              ..quadraticBezierTo(0, 0, 0, -s),
            paint,
          );
          break;
      }
      canvas.restore();
    }
    for (final f in fx.texts) {
      final k = f.t / f.life;
      final pop = k < 0.15 ? Curves.easeOutBack.transform(k / 0.15) : 1.0;
      final alpha = k > 0.7 ? (1 - (k - 0.7) / 0.3) : 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: f.text,
          style: AppText.style(f.size * pop, color: f.color.withValues(alpha: alpha), weight: 700, spacing: 1, shadows: [
            Shadow(color: f.shadow.withValues(alpha: alpha), offset: Offset(0, f.size * 0.09)),
            Shadow(color: f.shadow.withValues(alpha: 0.35 * alpha), blurRadius: f.size * 0.3, offset: Offset(0, f.size * 0.16)),
          ]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(f.x, f.y - f.rise * Curves.easeOut.transform(k));
      canvas.rotate(f.angle);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    _hammer(canvas, size);
  }

  void _hammer(Canvas canvas, Size size) {
    final pos = fx.hammerPos;
    if (pos == null) return;
    final u = math.max(34.0, fx.hammerScale);
    final lift = fx.hammerLift.clamp(0.0, 1.2);
    // Held sideways: handle points right. Raised = handle tipped up; slam levels it out.
    final head = pos.translate(lift * u * 0.14, -lift * u * 0.3);
    final tilt = math.pi / 2 + 0.08 - 0.6 * lift;

    // Aim ring + soft ground shadow (straight below the head).
    if (fx.mouseHover) {
      canvas.drawCircle(
        pos,
        u * (0.26 - 0.06 * (1 - lift.clamp(0.0, 1.0))),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.ink.withValues(alpha: 0.28),
      );
    }
    final near = 1 - lift.clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(center: pos.translate(0, u * 0.12), width: u * (0.6 + 0.4 * near), height: u * 0.2),
      Paint()
        ..color = const Color(0xFF020818).withValues(alpha: 0.2 + 0.25 * near)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * 0.08),
    );

    final bounds = Rect.fromCenter(center: pos, width: u * 6, height: u * 6);
    if (fx.hammerAlpha < 1) {
      canvas.saveLayer(bounds, Paint()..color = Colors.white.withValues(alpha: fx.hammerAlpha));
    }
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(tilt);

    final len = u * 1.5;
    final hw = u * 0.15;
    // Handle
    final handle = RRect.fromRectAndRadius(Rect.fromLTRB(-hw / 2, -len, hw / 2, 0), Radius.circular(hw / 2));
    canvas.drawRRect(
      handle,
      Paint()
        ..shader = const LinearGradient(colors: [Color(0xFFF1CE9C), Color(0xFFD9A468), Color(0xFFBF8650)]).createShader(handle.outerRect),
    );
    canvas.save();
    canvas.clipRRect(handle);
    final wrap = Paint()
      ..color = const Color(0xFF8EDDB3)
      ..strokeWidth = u * 0.05;
    for (var y = -len; y < -len * 0.55; y += u * 0.12) {
      canvas.drawLine(Offset(-hw, y + u * 0.08), Offset(hw, y), wrap);
    }
    canvas.restore();
    canvas.drawCircle(Offset(0, -len), hw * 0.85, Paint()..color = const Color(0xFFFFD670));

    // Head
    final sq = 1 - 0.07 * fx.impactPulse;
    canvas.scale(1 + 0.08 * fx.impactPulse, sq);
    final hwid = u * 1.0, hh = u * 0.62;
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: hwid, height: hh), Radius.circular(u * 0.2));
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFB0A8), Color(0xFFFF8C84), Color(0xFFEA6A6A)],
        ).createShader(body.outerRect),
    );
    for (final side in [-1.0, 1.0]) {
      final cap = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(side * (hwid / 2 - u * 0.09), 0), width: u * 0.22, height: hh * 1.1),
        Radius.circular(u * 0.1),
      );
      canvas.drawRRect(
        cap,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF3CF), Color(0xFFFFD670), Color(0xFFF2B84B)]).createShader(cap.outerRect),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-hwid * 0.3, -hh * 0.38, hwid * 0.6, hh * 0.18), Radius.circular(u * 0.08)),
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
    canvas.restore();
    if (fx.hammerAlpha < 1) canvas.restore();
  }

  @override
  bool shouldRepaint(covariant EffectsPainter old) => true;
}
