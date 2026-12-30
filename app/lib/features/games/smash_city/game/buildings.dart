import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'models.dart';

/// Fraction of the box (width, height) each building type occupies.
const _wf = {
  BuildingType.house: 0.98,
  BuildingType.apartment: 0.82,
  BuildingType.skyscraper: 0.64,
  BuildingType.office: 1.0,
  BuildingType.tower: 0.58,
  BuildingType.shop: 1.0,
};
const _hf = {
  BuildingType.house: 0.74,
  BuildingType.apartment: 0.90,
  BuildingType.skyscraper: 1.0,
  BuildingType.office: 0.80,
  BuildingType.tower: 1.0,
  BuildingType.shop: 0.62,
};

Color _tone(Color c, double amt) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amt).clamp(0.0, 1.0)).toColor();
}

/// Soft clay-like rounded block: gradient + side light + gloss. No outline.
void _clay(Canvas c, Rect r, Color base, {double radius = 8}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  c.drawRRect(
    rr,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_tone(base, 0.06), base, _tone(base, -0.09)],
        stops: const [0, 0.5, 1],
      ).createShader(r),
  );
  // light from the left, soft shade on the right
  c.drawRRect(
    rr,
    Paint()
      ..shader = LinearGradient(
        colors: [Colors.white.withValues(alpha: 0.30), Colors.white.withValues(alpha: 0), Colors.black.withValues(alpha: 0.07)],
        stops: const [0, 0.45, 1],
      ).createShader(r),
  );
  // gloss
  if (r.width > 10 && r.height > 10) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(r.left + r.width * 0.09, r.top + math.min(r.height * 0.05, 5), r.width * 0.22, math.min(r.height * 0.5, r.width * 0.9)),
        Radius.circular(radius),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)],
        ).createShader(r),
    );
  }
}

void _roundedPoly(Canvas c, List<Offset> pts, Color fill, double round) {
  final path = Path()..addPolygon(pts, true);
  final top = pts.map((p) => p.dy).reduce(math.min);
  final bottom = pts.map((p) => p.dy).reduce(math.max);
  final bounds = Rect.fromLTRB(pts.map((p) => p.dx).reduce(math.min), top, pts.map((p) => p.dx).reduce(math.max), bottom);
  final shader = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [_tone(fill, 0.07), _tone(fill, -0.07)],
  ).createShader(bounds);
  c.drawPath(path, Paint()..shader = shader);
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = round
      ..strokeJoin = StrokeJoin.round
      ..shader = shader,
  );
}

void _windows(Canvas c, Rect area, int cols, int rows, int seed, BuildingStyle st, {double litChance = 0.75}) {
  final rnd = math.Random(seed);
  final gx = area.width * 0.2 / cols;
  final gy = area.height * 0.2 / rows;
  final ww = (area.width - gx * (cols + 1)) / cols;
  final wh = (area.height - gy * (rows + 1)) / rows;
  final unlit = _tone(st.body, -0.13);
  for (var r = 0; r < rows; r++) {
    for (var col = 0; col < cols; col++) {
      final on = rnd.nextDouble() < litChance;
      final rect = Rect.fromLTWH(area.left + gx + col * (ww + gx), area.top + gy + r * (wh + gy), ww, wh);
      final rr = RRect.fromRectAndRadius(rect, Radius.circular(math.min(ww, wh) * 0.32));
      c.drawRRect(
        rr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: on ? [Colors.white, st.accent] : [_tone(unlit, -0.05), unlit],
          ).createShader(rect),
      );
    }
  }
}

/// Draws a building filling the bottom-center of [s].
/// [armor]: 0 none, 2 intact plates, 1 damaged plates.
void drawBuilding(Canvas c, Size s, BuildingType type, int seed, {bool golden = false, int armor = 0, double time = 0, bool tell = false}) {
  final W = s.width * _wf[type]!;
  final H = s.height * _hf[type]!;
  final st = golden ? goldenStyle : buildingStyles[type]!;
  final rad = W * 0.1;
  c.save();
  c.translate((s.width - W) / 2, s.height - H);
  switch (type) {
    case BuildingType.house:
      _clay(c, Rect.fromLTWH(W * 0.70, H * 0.06, W * 0.13, H * 0.26), _tone(st.roof, 0.12), radius: 4);
      _clay(c, Rect.fromLTWH(W * 0.08, H * 0.40, W * 0.84, H * 0.60), st.body, radius: rad);
      _roundedPoly(c, [Offset(W * 0.02, H * 0.47), Offset(W / 2, H * 0.03), Offset(W * 0.98, H * 0.47)], st.roof, W * 0.08);
      c.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(W * 0.41, H * 0.70, W * 0.18, H * 0.30), topLeft: Radius.circular(W * 0.09), topRight: Radius.circular(W * 0.09)),
        Paint()..color = _tone(st.roof, -0.12).withValues(alpha: 0.9),
      );
      _windows(c, Rect.fromLTWH(W * 0.12, H * 0.5, W * 0.28, H * 0.26), 1, 1, seed, st, litChance: 1);
      _windows(c, Rect.fromLTWH(W * 0.60, H * 0.5, W * 0.28, H * 0.26), 1, 1, seed + 1, st, litChance: 1);
      c.drawCircle(Offset(W * 0.5, H * 0.30), W * 0.055, Paint()..color = Colors.white.withValues(alpha: 0.85));
      break;
    case BuildingType.apartment:
      _clay(c, Rect.fromLTWH(W * 0.06, H * 0.07, W * 0.88, H * 0.93), st.body, radius: rad);
      _clay(c, Rect.fromLTWH(-W * 0.01, H * 0.01, W * 1.02, H * 0.10), st.roof, radius: H * 0.05);
      _clay(c, Rect.fromLTWH(W * 0.64, -H * 0.03, W * 0.2, H * 0.06), _tone(st.roof, 0.1), radius: 4);
      _windows(c, Rect.fromLTWH(W * 0.12, H * 0.14, W * 0.76, H * 0.64), 3, 5, seed, st);
      c.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(W * 0.38, H * 0.82, W * 0.24, H * 0.18), topLeft: Radius.circular(W * 0.12), topRight: Radius.circular(W * 0.12)),
        Paint()..color = _tone(st.roof, -0.05),
      );
      break;
    case BuildingType.skyscraper:
      c.drawLine(Offset(W / 2, H * 0.08), Offset(W / 2, H * 0.01), Paint()..color = _tone(st.roof, -0.1)..strokeWidth = W * 0.04..strokeCap = StrokeCap.round);
      c.drawCircle(Offset(W / 2, H * 0.01), W * 0.05, Paint()..color = const Color(0xFFFF8C84));
      _clay(c, Rect.fromLTWH(W * 0.26, H * 0.06, W * 0.48, H * 0.16), st.roof, radius: rad);
      _clay(c, Rect.fromLTWH(W * 0.08, H * 0.19, W * 0.84, H * 0.81), st.body, radius: rad);
      _windows(c, Rect.fromLTWH(W * 0.14, H * 0.24, W * 0.72, H * 0.68), 4, 8, seed, st, litChance: 0.85);
      _windows(c, Rect.fromLTWH(W * 0.31, H * 0.08, W * 0.38, H * 0.11), 2, 1, seed + 3, st);
      break;
    case BuildingType.office:
      _clay(c, Rect.fromLTWH(W * 0.14, H * 0.04, W * 0.28, H * 0.22), st.roof, radius: rad * 0.8);
      _clay(c, Rect.fromLTWH(W * 0.62, H * 0.12, W * 0.18, H * 0.14), _tone(st.roof, 0.1), radius: rad * 0.8);
      _clay(c, Rect.fromLTWH(0, H * 0.20, W, H * 0.80), st.body, radius: rad * 1.2);
      for (var i = 0; i < 4; i++) {
        final r = Rect.fromLTWH(W * 0.07, H * (0.28 + i * 0.145), W * 0.86, H * 0.09);
        c.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(H * 0.04)),
          Paint()
            ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, st.accent]).createShader(r),
        );
      }
      c.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(W * 0.42, H * 0.86, W * 0.16, H * 0.14), topLeft: Radius.circular(W * 0.08), topRight: Radius.circular(W * 0.08)),
        Paint()..color = _tone(st.roof, -0.08),
      );
      break;
    case BuildingType.tower:
      c.drawLine(Offset(W / 2, H * 0.2), Offset(W / 2, H * 0.01), Paint()..color = _tone(st.roof, -0.1)..strokeWidth = W * 0.035..strokeCap = StrokeCap.round);
      _roundedPoly(c, [Offset(W * 0.20, H * 0.98), Offset(W * 0.40, H * 0.40), Offset(W * 0.60, H * 0.40), Offset(W * 0.80, H * 0.98)], st.body, W * 0.06);
      _clay(c, Rect.fromLTWH(0, H * 0.24, W, H * 0.13), st.roof, radius: H * 0.065);
      c.drawArc(
        Rect.fromLTWH(W * 0.2, H * 0.1, W * 0.6, H * 0.22),
        math.pi,
        math.pi,
        true,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, st.accent])
              .createShader(Rect.fromLTWH(W * 0.2, H * 0.1, W * 0.6, H * 0.22)),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(W * 0.45, H * 0.58, W * 0.1, H * 0.08), Radius.circular(4)),
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      break;
    case BuildingType.shop:
      _clay(c, Rect.fromLTWH(W * 0.03, H * 0.28, W * 0.94, H * 0.72), st.body, radius: rad);
      _clay(c, Rect.fromLTWH(W * 0.22, 0, W * 0.56, H * 0.27), st.accent, radius: rad);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(W * 0.30, H * 0.07, W * 0.40, H * 0.045), const Radius.circular(4)), Paint()..color = st.roof);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(W * 0.30, H * 0.15, W * 0.26, H * 0.045), const Radius.circular(4)), Paint()..color = _tone(st.roof, 0.12));
      const n = 6;
      final sw = W / n;
      for (var i = 0; i < n; i++) {
        final r = Rect.fromLTWH(i * sw, H * 0.30, sw, H * 0.20);
        c.drawPath(
          Path()
            ..moveTo(r.left, r.top)
            ..lineTo(r.right, r.top)
            ..lineTo(r.right, r.bottom - 2)
            ..arcToPoint(Offset(r.left, r.bottom - 2), radius: Radius.circular(sw / 2), clockwise: true)
            ..close(),
          Paint()..color = i.isEven ? st.roof : Colors.white,
        );
      }
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(W * 0.10, H * 0.58, W * 0.42, H * 0.30), Radius.circular(W * 0.06)),
        Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, const Color(0xFFD7EEFF)]).createShader(Rect.fromLTWH(W * 0.10, H * 0.58, W * 0.42, H * 0.30)),
      );
      c.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(W * 0.62, H * 0.56, W * 0.22, H * 0.44), topLeft: Radius.circular(W * 0.1), topRight: Radius.circular(W * 0.1)),
        Paint()..color = _tone(st.roof, -0.1),
      );
      break;
  }

  if (armor > 0) _drawArmor(c, W, H, armor == 1, seed);
  if (golden) _drawSparkles(c, W, H, time);
  if (tell) _drawTell(c, W, H, time);
  c.restore();
}

void _drawArmor(Canvas c, double W, double H, bool damaged, int seed) {
  const steel = Color(0xFFB9C5DC);
  for (final y in [0.30, 0.62]) {
    final r = Rect.fromLTWH(-W * 0.02, H * y, W * 1.04, H * 0.17);
    _clay(c, r, steel, radius: H * 0.04);
    final rivet = Paint()..color = const Color(0xFF8493B3);
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(W * (0.1 + i * 0.27), H * y + H * 0.085), W * 0.028, rivet);
      c.drawCircle(Offset(W * (0.1 + i * 0.27) - 0.8, H * y + H * 0.085 - 0.8), W * 0.012, Paint()..color = Colors.white.withValues(alpha: 0.7));
    }
  }
  if (damaged) {
    final rnd = math.Random(seed);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, W * 0.02)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF6A5A7A).withValues(alpha: 0.7);
    for (var i = 0; i < 3; i++) {
      final x = W * (0.25 + 0.25 * i + rnd.nextDouble() * 0.05);
      c.drawPath(
        Path()
          ..moveTo(x, H * 0.31)
          ..lineTo(x + W * 0.05, H * 0.37)
          ..lineTo(x - W * 0.02, H * 0.43),
        p,
      );
    }
  }
}

void _drawSparkles(Canvas c, double W, double H, double time) {
  void star(Offset o, double r, double a) {
    final p = Path()
      ..moveTo(o.dx, o.dy - r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r);
    c.drawPath(p, Paint()..color = Colors.white.withValues(alpha: a));
  }

  for (var i = 0; i < 3; i++) {
    final ph = (math.sin(time * 5 + i * 2.1) * 0.5 + 0.5);
    star(Offset(W * (0.2 + 0.3 * i), H * (0.18 + 0.22 * ((i * 2) % 3))), W * (0.07 + 0.07 * ph), 0.4 + 0.6 * ph);
  }
}

/// A faint flickering spark: the only hint that this "building" is a bomb.
void _drawTell(Canvas c, double W, double H, double time) {
  final on = math.sin(time * 17) > 0.2;
  final o = Offset(W * 0.5, math.max(2.0, H * 0.01));
  c.drawCircle(o, W * 0.035, Paint()..color = const Color(0xFFFFB347).withValues(alpha: on ? 0.9 : 0.25));
  c.drawCircle(o, W * 0.015, Paint()..color = Colors.white.withValues(alpha: on ? 1 : 0.3));
}

/// Item box height for bombs / clocks (they are round, so shorter than buildings).
double itemHeight(double boxW) => boxW * 0.95;

void drawBomb(Canvas c, Size s, double t) {
  final h = itemHeight(s.width);
  final r = math.min(s.width * 0.42, h * 0.40);
  final center = Offset(s.width / 2, s.height - r - h * 0.03);

  // body
  final body = Rect.fromCircle(center: center, radius: r);
  c.drawCircle(
    center,
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.4, -0.5),
        radius: 1.15,
        colors: const [Color(0xFF7A7188), Color(0xFF3A3445), Color(0xFF26212F)],
        stops: const [0, 0.6, 1],
      ).createShader(body),
  );
  // danger pulse
  final pulse = (math.sin(t * 9) * 0.5 + 0.5);
  c.drawCircle(center, r, Paint()..color = const Color(0xFFFF6B6B).withValues(alpha: 0.10 + 0.14 * pulse));
  // gloss
  c.drawOval(Rect.fromCenter(center: center.translate(-r * 0.42, -r * 0.5), width: r * 0.55, height: r * 0.32), Paint()..color = Colors.white.withValues(alpha: 0.35));

  // angry face
  final eyeY = center.dy + r * 0.02;
  for (final sx in [-1.0, 1.0]) {
    final ec = Offset(center.dx + sx * r * 0.32, eyeY);
    c.drawOval(Rect.fromCenter(center: ec, width: r * 0.34, height: r * 0.42), Paint()..color = Colors.white);
    c.drawCircle(ec.translate(-sx * r * 0.03, r * 0.06), r * 0.08, Paint()..color = const Color(0xFF26212F));
    c.drawLine(
      ec.translate(-sx * r * 0.2, -r * 0.3 + sx * 0),
      ec.translate(sx * r * 0.2, -r * 0.14),
      Paint()
        ..color = const Color(0xFFFF8C84)
        ..strokeWidth = r * 0.1
        ..strokeCap = StrokeCap.round,
    );
  }
  c.drawArc(
    Rect.fromCenter(center: Offset(center.dx, center.dy + r * 0.52), width: r * 0.5, height: r * 0.3),
    math.pi,
    math.pi,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.08
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFF8C84),
  );

  // cap + fuse
  final cap = Rect.fromCenter(center: Offset(center.dx + r * 0.1, center.dy - r * 1.0), width: r * 0.5, height: r * 0.28);
  c.drawRRect(RRect.fromRectAndRadius(cap, Radius.circular(r * 0.1)), Paint()..color = const Color(0xFFB9AFC4));
  final fuseStart = Offset(cap.center.dx, cap.top + 2);
  final fuseEnd = Offset(cap.center.dx + r * 0.5, cap.top - r * 0.5);
  c.drawPath(
    Path()
      ..moveTo(fuseStart.dx, fuseStart.dy)
      ..quadraticBezierTo(fuseStart.dx + r * 0.05, fuseStart.dy - r * 0.45, fuseEnd.dx, fuseEnd.dy),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.09
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFE9D3AE),
  );
  // spark
  final sp = 1 + 0.35 * math.sin(t * 22);
  c.drawCircle(fuseEnd, r * 0.26 * sp, Paint()..color = const Color(0xFFFFB347).withValues(alpha: 0.45));
  c.drawCircle(fuseEnd, r * 0.13 * sp, Paint()..color = const Color(0xFFFFE066));
  c.drawCircle(fuseEnd, r * 0.06, Paint()..color = Colors.white);
}

void drawClock(Canvas c, Size s, double t) {
  final h = itemHeight(s.width);
  final r = math.min(s.width * 0.42, h * 0.40);
  final center = Offset(s.width / 2, s.height - r - h * 0.03);
  // bells
  for (final sx in [-1.0, 1.0]) {
    c.drawCircle(center.translate(sx * r * 0.7, -r * 0.85), r * 0.22, Paint()..color = const Color(0xFFFFD670));
  }
  final ring = Rect.fromCircle(center: center, radius: r);
  c.drawCircle(
    center,
    r,
    Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFB4E0FB), Color(0xFF6FB4EA)]).createShader(ring),
  );
  c.drawCircle(center, r * 0.8, Paint()..color = const Color(0xFFFFFAF0));
  c.drawCircle(center, r * 0.8, Paint()..shader = const RadialGradient(colors: [Color(0x00FFFFFF), Color(0x14000000)], stops: [0.7, 1]).createShader(Rect.fromCircle(center: center, radius: r * 0.8)));
  final tick = Paint()
    ..color = const Color(0xFF9AA8C0)
    ..strokeWidth = r * 0.05
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    final o = Offset(math.sin(a), -math.cos(a));
    c.drawLine(center + o * (r * 0.62), center + o * (r * 0.72), tick);
  }
  // hands
  final ma = t * 4.0;
  final ha = t * 0.33;
  c.drawLine(center, center + Offset(math.sin(ha), -math.cos(ha)) * (r * 0.38), Paint()..color = AppInk.c..strokeWidth = r * 0.1..strokeCap = StrokeCap.round);
  c.drawLine(center, center + Offset(math.sin(ma), -math.cos(ma)) * (r * 0.55), Paint()..color = const Color(0xFFFF8C84)..strokeWidth = r * 0.07..strokeCap = StrokeCap.round);
  c.drawCircle(center, r * 0.07, Paint()..color = AppInk.c);
  // plus badge
  final b = center.translate(r * 0.82, -r * 0.7);
  c.drawCircle(b, r * 0.3, Paint()..color = const Color(0xFF59C99A));
  final plus = Paint()
    ..color = Colors.white
    ..strokeWidth = r * 0.1
    ..strokeCap = StrokeCap.round;
  c.drawLine(b.translate(-r * 0.13, 0), b.translate(r * 0.13, 0), plus);
  c.drawLine(b.translate(0, -r * 0.13), b.translate(0, r * 0.13), plus);
}

class AppInk {
  static const c = Color(0xFF4B3A52);
}

/// Smashed building: split along a jagged crack, upper half toppling.
void drawBrokenBuilding(Canvas c, Size s, BuildingType type, int seed, double tilt, double smashT, {bool golden = false}) {
  final rnd = math.Random(seed * 31 + 7);
  const n = 7;
  final pts = <Offset>[
    for (var i = 0; i < n; i++) Offset(s.width * i / (n - 1), s.height * (0.50 + (rnd.nextDouble() - 0.5) * 0.18)),
  ];
  const pad = 40.0;
  final top = Path()
    ..moveTo(-pad, -pad)
    ..lineTo(s.width + pad, -pad)
    ..lineTo(s.width + pad, pts.last.dy);
  for (var i = n - 1; i >= 0; i--) {
    top.lineTo(pts[i].dx, pts[i].dy);
  }
  top
    ..lineTo(-pad, pts.first.dy)
    ..close();
  final bottom = Path()..moveTo(-pad, pts.first.dy);
  for (final p in pts) {
    bottom.lineTo(p.dx, p.dy);
  }
  bottom
    ..lineTo(s.width + pad, pts.last.dy)
    ..lineTo(s.width + pad, s.height + pad)
    ..lineTo(-pad, s.height + pad)
    ..close();

  final sep = Curves.easeOut.transform((smashT / 0.14).clamp(0.0, 1.0));
  final topple = Curves.easeOut.transform((smashT / 0.55).clamp(0.0, 1.0));
  final shake = math.sin(smashT * 70) * s.width * 0.02 * math.max(0.0, 1 - smashT * 4);
  final flash = math.max(0.0, 1 - smashT / 0.12);

  Paint layerPaint() => Paint()
    ..colorFilter = flash > 0 ? ColorFilter.mode(Colors.white.withValues(alpha: 0.8 * flash), BlendMode.srcATop) : null;
  final bounds = Rect.fromLTWH(-pad, -pad, s.width + pad * 2, s.height + pad * 2);

  final line = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final p in pts) {
    line.lineTo(p.dx, p.dy);
  }
  c.drawPath(
    line,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.height * 0.07 * sep
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF9C7F73),
  );

  c.save();
  c.translate(shake, 0);
  c.clipPath(bottom);
  c.saveLayer(bounds, layerPaint());
  drawBuilding(c, s, type, seed, golden: golden, time: smashT);
  _drawCracks(c, s, seed);
  c.restore();
  c.restore();

  c.save();
  final pivot = Offset(s.width * (tilt >= 0 ? 0.85 : 0.15), pts[n ~/ 2].dy);
  c.translate(shake + tilt * s.width * 0.10 * topple, -s.height * 0.05 * sep + s.height * 0.015 * topple);
  c.translate(pivot.dx, pivot.dy);
  c.rotate(tilt * 0.34 * (0.5 * sep + 0.5 * topple));
  c.translate(-pivot.dx, -pivot.dy);
  c.clipPath(top);
  c.saveLayer(bounds, layerPaint());
  drawBuilding(c, s, type, seed, golden: golden, time: smashT);
  _drawCracks(c, s, seed);
  c.restore();
  c.restore();

  // soft impact burst
  if (smashT < 0.2) {
    final k = smashT / 0.2;
    final center = Offset(s.width / 2, pts[n ~/ 2].dy);
    final r = s.width * (0.2 + 0.55 * k);
    final star = Path();
    for (var i = 0; i < 16; i++) {
      final rad = i.isEven ? r : r * 0.5;
      final a = i * math.pi / 8;
      final o = center + Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        star.moveTo(o.dx, o.dy);
      } else {
        star.lineTo(o.dx, o.dy);
      }
    }
    star.close();
    c.drawPath(star, Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.9 * (1 - k)));
    c.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFFFB86B).withValues(alpha: 1 - k),
    );
  }
}

void _drawCracks(Canvas c, Size s, int seed) {
  final rnd = math.Random(seed);
  final center = Offset(s.width * (0.4 + rnd.nextDouble() * 0.2), s.height * (0.45 + rnd.nextDouble() * 0.15));
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.8, s.width * 0.022)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF8A6A5E).withValues(alpha: 0.85);
  for (var i = 0; i < 6; i++) {
    final ang = i * math.pi / 3 + rnd.nextDouble() * 0.7;
    var q = center;
    final path = Path()..moveTo(q.dx, q.dy);
    for (var k = 0; k < 3; k++) {
      final len = s.width * (0.1 + rnd.nextDouble() * 0.13);
      final a = ang + (rnd.nextDouble() - 0.5) * 0.9;
      q = q + Offset(math.cos(a) * len, math.sin(a) * len);
      path.lineTo(q.dx, q.dy);
    }
    c.drawPath(path, p);
  }
}
