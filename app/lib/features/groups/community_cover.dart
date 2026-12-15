import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/decode_width.dart';
import '../../core/theme/app_theme.dart';

/// A community's cover: its photo when it has one, otherwise indigo survey contours drawn from its id, so each
/// community keeps its own picture without anyone uploading one. The contours also show while the photo loads or if
/// it fails.
class CommunityCover extends StatelessWidget {
  const CommunityCover({super.key, required this.groupId, this.photoUrl, this.radius = 14});

  final String groupId;
  final String? photoUrl;
  final double radius;

  static const _palettes = [
    [procapNavyGlow, procapNavy],
    [procapIce, Color(0xFF4A6AB8)],
    [Color(0xFF7AA0EC), Color(0xFF15255A)],
    [Color(0xFF213A85), Color(0xFF0A1A40)],
    [Color(0xFFCFDDFB), Color(0xFF7AA0EC)],
  ];

  @override
  Widget build(BuildContext context) {
    final seed = groupId.codeUnits.fold(7, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);
    final colors = _palettes[seed % _palettes.length];
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
          ),
          child: CustomPaint(
            painter: _Contours(seed: seed, light: colors.first.computeLuminance() > 0.4),
            child: switch (photoUrl) {
              final url? => LayoutBuilder(
                  builder: (context, box) => Image.network(
                    url,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    cacheWidth: coverDecodeWidth(context, box.biggest),
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
                ),
              null => const SizedBox.expand(),
            },
          ),
        ),
      ),
    );
  }
}

class _Contours extends CustomPainter {
  const _Contours({required this.seed, required this.light});

  final int seed;
  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final paint = Paint()
      ..color = (light ? const Color(0xFF0A1A40) : Colors.white).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1, size.shortestSide / 90);
    final centre = Offset(size.width * (0.2 + random.nextDouble() * 0.6), size.height * (0.2 + random.nextDouble() * 0.6));
    final phase = random.nextDouble() * pi;
    final step = size.longestSide / 9;
    for (var ring = 1; ring <= 10; ring++) {
      final path = Path();
      for (var k = 0; k <= 64; k++) {
        final angle = k / 64 * 2 * pi;
        final radius = ring * step * (1 + 0.14 * sin(angle * 3 + phase + ring * 0.4) + 0.06 * cos(angle * 5));
        final point = centre + Offset(cos(angle) * radius * 1.25, sin(angle) * radius);
        k == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_Contours oldDelegate) => oldDelegate.seed != seed || oldDelegate.light != light;
}
