import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'insights_stage.dart';

typedef RingPart = ({IconData icon, String label, int count, Color color});

/// The ring's parts, each kind of reaction in its own colour everywhere.
List<RingPart> reactionParts(AppLocalizations l10n, {required int likes, required int comments, required int shares, int? saves}) => [
      (icon: Icons.favorite, label: l10n.insightsLikes, count: likes, color: chartPink),
      (icon: Icons.chat_bubble, label: l10n.insightsComments, count: comments, color: chartBlue),
      (icon: Icons.send, label: l10n.insightsShares, count: shares, color: chartGreen),
      if (saves != null) (icon: Icons.bookmark, label: l10n.insightsSaves, count: saves, color: chartAmber),
    ];

/// How a total splits into [parts]: a ring with the total inside, and each part's number and percent beside it.
class ShareRing extends StatelessWidget {
  const ShareRing({super.key, required this.parts});

  final List<RingPart> parts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final total = parts.fold(0, (sum, part) => sum + part.count);
    return Row(
      spacing: Spacing.x4,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, drawn, child) => CustomPaint(painter: _RingPainter(parts, total, drawn), child: child),
          child: SizedBox.square(
            dimension: 124,
            child: Padding(
              padding: const EdgeInsets.all(Spacing.x6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(
                      insightsNumber.format(total),
                      style: text.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    Text(l10n.insightsInTotal, style: text.bodySmall?.copyWith(color: procapCardHeadline)),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Column(
            spacing: Spacing.x2,
            children: [
              for (final part in parts)
                MergeSemantics(
                  child: Row(
                    spacing: Spacing.x2,
                    children: [
                      Icon(part.icon, size: 18, color: part.color),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(part.label, style: text.bodySmall?.copyWith(color: procapCardHeadline)),
                            Text(insightsNumber.format(part.count), style: text.titleSmall?.copyWith(color: Colors.white)),
                          ],
                        ),
                      ),
                      Text(
                        l10n.insightsPercent(total == 0 ? 0 : (part.count * 100 / total).round()),
                        style: text.labelLarge?.copyWith(color: procapCardHeadline),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.parts, this.total, this.drawn);

  final List<RingPart> parts;
  final int total;

  /// How far round the ring is drawn, 0 to 1.
  final double drawn;

  static const _width = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(_width / 2 + 4);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    canvas.drawArc(ring, 0, 2 * math.pi, false, paint..color = Colors.white.withValues(alpha: 0.07));
    if (total == 0) return;
    final filled = parts.where((part) => part.count > 0).length;
    // A thin gap between neighbours; a single part closes the ring.
    final gap = filled > 1 ? 0.05 : 0.0;
    var start = -math.pi / 2;
    for (final part in parts) {
      final sweep = part.count / total * 2 * math.pi * drawn;
      // A very small part still shows as a thin line.
      final visible = part.count == 0 ? 0.0 : math.max(0.02, sweep - gap);
      canvas
        ..drawArc(
          ring,
          start,
          visible,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _width
            ..color = part.color.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        )
        ..drawArc(ring, start, visible, false, paint..color = part.color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.drawn != drawn || old.parts != parts;
}
