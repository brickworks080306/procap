import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'insights_stage.dart';

/// Numbers over days as one glowing line, for a [NightPanel]. Touch or slide across to read a day; until then the
/// highest day is named, or for numbers that add up ([addsUp]) the last one. Screen readers hear [label] and that day.
class LightTrailChart extends StatefulWidget {
  const LightTrailChart({super.key, required this.days, required this.values, required this.color, required this.label, this.addsUp = false});

  final List<DateTime> days;

  /// One number for each of [days], at least one.
  final List<int> values;
  final Color color;
  final String label;
  final bool addsUp;

  @override
  State<LightTrailChart> createState() => _LightTrailChartState();
}

class _LightTrailChartState extends State<LightTrailChart> {
  static const _height = 130.0;

  int? _touched;

  @override
  void didUpdateWidget(LightTrailChart old) {
    super.didUpdateWidget(old);
    if (old.values.length != widget.values.length) _touched = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final small = text.bodySmall?.copyWith(color: procapCardHeadline);
    final date = DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());
    final values = widget.values;
    final highest = values.reduce(math.max);
    final shown = _touched ?? (widget.addsUp ? values.length - 1 : values.indexOf(highest));
    final named = widget.addsUp
        ? l10n.insightsSoFar(insightsNumber.format(values.last))
        : l10n.insightsBestDay(insightsNumber.format(highest));
    return Semantics(
      label: '${widget.label}. $named',
      excludeSemantics: true,
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, box) {
              void touch(Offset at) {
                final day = (at.dx / box.maxWidth * (values.length - 1)).round().clamp(0, values.length - 1);
                setState(() => _touched = day);
              }

              return GestureDetector(
                onTapDown: (details) => touch(details.localPosition),
                onHorizontalDragUpdate: (details) => touch(details.localPosition),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(Object.hashAll(values)),
                  tween: Tween(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, drawn, _) => CustomPaint(
                    size: Size(box.maxWidth, _height),
                    painter: _LightTrailPainter(values, shown, widget.color, drawn),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: Spacing.x2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(date.format(widget.days.first), style: small),
              Flexible(
                child: Text(
                  _touched == null ? named : '${date.format(widget.days[shown])}: ${insightsNumber.format(values[shown])}',
                  style: text.labelLarge?.copyWith(color: procapWindowLight),
                ),
              ),
              Text(date.format(widget.days.last), style: small),
            ],
          ),
        ],
      ),
    );
  }
}

class _LightTrailPainter extends CustomPainter {
  _LightTrailPainter(this.values, this.shown, this.color, this.drawn);

  final List<int> values;
  final int shown;
  final Color color;

  /// How much of the line is drawn from the left, 0 to 1.
  final double drawn;

  /// Room for the marker's glow at every edge.
  static const _edge = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final low = math.min(0, values.reduce(math.min));
    final range = math.max(1, values.reduce(math.max) - low);
    final ground = size.height - _edge;
    Offset point(int day) => Offset(
          values.length == 1 ? size.width / 2 : _edge + day / (values.length - 1) * (size.width - 2 * _edge),
          ground - (values[day] - low) / range * (ground - _edge),
        );

    final guide = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (final part in const [0.0, 0.5, 1.0]) {
      final y = ground - part * (ground - _edge);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), guide);
    }

    // A smooth curve that is flat where the numbers turn, so it never goes above or below a real one.
    final steps = [for (var day = 1; day < values.length; day++) point(day).dy - point(day - 1).dy];
    double slope(int day) {
      if (day == 0 || day == steps.length) return steps.isEmpty ? 0 : steps[day == 0 ? 0 : day - 1];
      final before = steps[day - 1];
      final after = steps[day];
      return before * after <= 0 ? 0 : 2 * before * after / (before + after);
    }

    final line = Path()..moveTo(point(0).dx, point(0).dy);
    for (var day = 1; day < values.length; day++) {
      final from = point(day - 1);
      final to = point(day);
      final third = (to.dx - from.dx) / 3;
      line.cubicTo(from.dx + third, from.dy + slope(day - 1) / 3, to.dx - third, to.dy - slope(day) / 3, to.dx, to.dy);
    }
    final under = Path.from(line)
      ..lineTo(point(values.length - 1).dx, ground)
      ..lineTo(point(0).dx, ground)
      ..close();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width * drawn, size.height))
      ..drawPath(
        under,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, ground), [color.withValues(alpha: 0.45), color.withValues(alpha: 0)]),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawPath(line, stroke)
      ..restore();
    if (drawn < 1) return;

    final marker = point(shown);
    canvas
      ..drawLine(marker, Offset(marker.dx, ground), Paint()..color = procapWindowLight.withValues(alpha: 0.5))
      ..drawCircle(
        marker,
        8,
        Paint()
          ..color = procapWindowLight.withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawCircle(marker, 6, Paint()..color = procapMidnight)
      ..drawCircle(marker, 4, Paint()..color = procapWindowLight);
  }

  @override
  bool shouldRepaint(_LightTrailPainter old) => old.drawn != drawn || old.shown != shown || old.values != values || old.color != color;
}
