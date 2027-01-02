import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The shape of the Stories row: a map pin filling [size], ProCap's mark for "a place": a round head whose sides run
/// straight on from the circle and meet in a softly rounded tip at the bottom middle.
Path pinPath(Size size) {
  final w = size.width;
  final h = size.height;
  final r = w / 2;
  // Where the sides leave the circle: the points whose tangents pass through the tip.
  final reach = h - r;
  final drop = r * r / reach;
  final across = r * math.sqrt(1 - math.pow(r / reach, 2));
  final left = Offset(r - across, r + drop);
  final right = Offset(r + across, r + drop);
  // The tip is rounded: the sides stop a little short and a curve joins them.
  const soften = 0.12;
  Offset towardsTip(Offset from) => Offset.lerp(Offset(r, h), from, soften)!;
  return Path()
    ..moveTo(towardsTip(left).dx, towardsTip(left).dy)
    ..lineTo(left.dx, left.dy)
    ..arcToPoint(right, radius: Radius.circular(r), largeArc: true)
    ..lineTo(towardsTip(right).dx, towardsTip(right).dy)
    ..quadraticBezierTo(r, h, towardsTip(left).dx, towardsTip(left).dy)
    ..close();
}

/// How far the round hole in a hollow pin reaches from its middle, as a share of the pin's width.
const pinHoleRadius = 0.36;

/// [pinPath] with a round hole in its head, like a map marker: fill it to draw a hollow pin.
Path hollowPinPath(Size size) => Path.combine(
      PathOperation.difference,
      pinPath(size),
      Path()..addOval(Rect.fromCircle(center: Offset(size.width / 2, size.width / 2), radius: size.width * pinHoleRadius)),
    );

/// Paints a story's hollow pin, shading from [colour] at the top to [bottomColour], standing on a small shadow.
class StoryPinPainter extends CustomPainter {
  const StoryPinPainter({required this.colour, required this.bottomColour});

  final Color colour;
  final Color bottomColour;

  @override
  void paint(Canvas canvas, Size size) {
    // A small oval on the ground under the tip, as a pin standing on a map.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2, size.height + 1), width: size.width * 0.42, height: 6),
      Paint()
        ..color = const Color(0x400A1A40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    final shade = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [colour, bottomColour]);
    canvas.drawPath(hollowPinPath(size), Paint()..shader = shade.createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(StoryPinPainter old) => old.colour != colour || old.bottomColour != bottomColour;
}
