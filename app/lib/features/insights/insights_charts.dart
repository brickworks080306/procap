import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// The insights screen's colours, one per tile (visits, reached, likes and comments, followers). Bright enough on navy
/// and as fills on light surfaces; never used for text on light surfaces.
const insightColors = [procapViolet, procapMint, procapCoral, procapAmber];

const _drawIn = Duration(milliseconds: 700);

/// A smooth line over each day's number with a soft fill under it, drawn in from the left. Screen readers hear
/// [label] instead of the shape.
class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.values, required this.color, required this.label});

  final List<int> values;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final grid = Theme.of(context).colorScheme.outlineVariant;
    final dot = Theme.of(context).colorScheme.surface;
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(Object.hash(Object.hashAll(values), color)),
          tween: Tween(begin: 0, end: 1),
          duration: _drawIn,
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => CustomPaint(
            size: const Size(double.infinity, 150),
            painter: _TrendPainter(values, color, grid, dot, progress),
          ),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values, this.color, this.grid, this.dot, this.progress);

  final List<int> values;
  final Color color;
  final Color grid;
  final Color dot;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var line = 0; line < 3; line++) {
      final y = size.height - 6 - line * (size.height - 18) / 2;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), gridPaint);
      }
    }
    if (values.length < 2) return;

    final highest = math.max(1, values.reduce(math.max));
    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(size.width * i / (values.length - 1), size.height - 6 - (math.max(0, values[i]) / highest) * (size.height - 18)),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final middleX = (points[i - 1].dx + points[i].dx) / 2;
      line.cubicTo(middleX, points[i - 1].dy, middleX, points[i].dy, points[i].dx, points[i].dy);
    }
    final fill = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height))
      ..drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      )
      ..restore();

    final peak = points[values.indexOf(values.reduce(math.max))];
    if (peak.dx <= size.width * progress) {
      canvas
        ..drawCircle(peak, 7, Paint()..color = dot)
        ..drawCircle(peak, 5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.progress != progress || old.color != color || old.values != values;
}

/// A ring cut into one coloured slice per value, swept in when it first shows.
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.values, required this.colors, required this.centre});

  final List<int> values;
  final List<Color> colors;
  final Widget centre;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 132,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: _drawIn,
        curve: Curves.easeOutCubic,
        builder: (context, progress, child) => CustomPaint(painter: _DonutPainter(values, colors, progress), child: child),
        child: Center(child: centre),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors, this.progress);

  final List<int> values;
  final List<Color> colors;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0, (sum, value) => sum + value);
    if (total == 0) return;
    const stroke = 18.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final gap = values.length > 1 ? 0.06 : 0.0;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi * progress;
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(0.01, sweep - gap),
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.progress != progress || old.values != values;
}

/// A rounded bar filled to [fraction] in [color], growing in when it first shows.
class ColourBar extends StatelessWidget {
  const ColourBar({super.key, required this.fraction, required this.color, this.height = 10});

  final double fraction;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: height,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(height)),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraction.clamp(0, 1)),
          duration: _drawIn,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => FractionallySizedBox(
            widthFactor: value,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [color.withValues(alpha: 0.75), color]),
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small rounded label: up in green, down in coral, the same in grey.
class ChangePill extends StatelessWidget {
  const ChangePill({super.key, required this.text, required this.direction});

  final String text;

  /// Above zero is up, below zero is down.
  final int direction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = direction > 0 ? procapMint : (direction < 0 ? procapCoral : colors.outline);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.x2, vertical: 2),
      decoration: BoxDecoration(color: tint.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurface)),
    );
  }
}
