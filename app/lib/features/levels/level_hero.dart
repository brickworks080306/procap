import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'level_path.dart';
import 'level_strip.dart';
import 'levels_repository.dart';

/// The top of Levels: your medal on its ribbon over survey contour lines, your points, the bar from this medal to
/// the next, and the week of your streak counting down to its +50.
class LevelHero extends StatelessWidget {
  const LevelHero({super.key, required this.level});

  final MyLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final next = level.nextMin == null ? null : level.level + 1;
    return NavyPanel(
      padding: const EdgeInsets.all(Spacing.x6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(top: -Spacing.x6, right: -Spacing.x6, width: 220, height: 160, child: IgnorePointer(child: CustomPaint(painter: _Contours()))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: Spacing.x4,
                children: [
                  _MedalOnRibbon(level: level.level),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.levelNumber(level.level).toUpperCase(),
                            style: text.labelMedium?.copyWith(color: procapCardLabel, fontFamily: procapMono, letterSpacing: 1.6)),
                        Text(l10n.levelName('${level.level}'), style: text.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.15)),
                        const SizedBox(height: Spacing.x1),
                        Text(l10n.pointsCount(level.points), style: text.titleLarge?.copyWith(color: procapAmber, fontFamily: procapMono)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.x6),
              Row(
                spacing: Spacing.x2,
                children: [
                  LevelBadge(level: level.level, size: 30),
                  Expanded(child: NavyProgress(value: level.progress, height: 12)),
                  if (next != null) Opacity(opacity: 0.6, child: LevelBadge(level: next, size: 30)),
                ],
              ),
              const SizedBox(height: Spacing.x2),
              Center(child: Text(nextLevelLine(l10n, level), style: text.bodyMedium?.copyWith(color: procapCardHeadline))),
              const Divider(height: Spacing.x8, color: Color(0x33FFFFFF)),
              _StreakWeek(level: level),
            ],
          ),
        ],
      ),
    );
  }
}

/// The medal, large, hanging from two ribbon tails in its metal.
class _MedalOnRibbon extends StatelessWidget {
  const _MedalOnRibbon({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 88,
        height: 104,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(top: 48, child: CustomPaint(size: const Size(64, 56), painter: _Ribbon(levelColors[level - 1]))),
            LevelBadge(level: level, size: 84),
          ],
        ),
      );
}

/// Two ribbon tails with notched ends, leaning out from under the medal.
class _Ribbon extends CustomPainter {
  const _Ribbon(this.metal);

  final Color metal;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Path tail(double from, double to) => Path()
      ..moveTo(from - 11, 0)
      ..lineTo(from + 11, 0)
      ..lineTo(to + 11, h)
      ..lineTo(to, h - 9)
      ..lineTo(to - 11, h)
      ..close();
    final paint = Paint()..color = Color.lerp(metal, Colors.black, 0.25)!;
    canvas.drawPath(tail(w * 0.36, w * 0.18), paint);
    canvas.drawPath(tail(w * 0.64, w * 0.82), paint..color = Color.lerp(metal, Colors.black, 0.1)!);
  }

  @override
  bool shouldRepaint(_Ribbon old) => old.metal != metal;
}

/// Faint survey contour lines in the card's top corner, as on the profile card.
class _Contours extends CustomPainter {
  const _Contours();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x1FFFFFFF);
    final centre = Offset(size.width * 0.85, size.height * 0.1);
    for (var ring = 1; ring <= 6; ring++) {
      final r = ring * 22.0;
      final path = Path();
      for (var step = 0; step <= 48; step++) {
        final angle = step / 48 * 2 * math.pi;
        // A gentle wobble, so the rings read as land contours rather than circles.
        final wobble = r * (1 + 0.08 * math.sin(angle * 3 + ring));
        final point = centre + Offset(math.cos(angle) * wobble * 1.3, math.sin(angle) * wobble);
        step == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path..close(), paint);
    }
  }

  @override
  bool shouldRepaint(_Contours old) => false;
}

/// The streak: its days, the longest, and seven segments for this week, lit up to today, towards the +50 bonus on
/// every 7th day.
class _StreakWeek extends StatelessWidget {
  const _StreakWeek({required this.level});

  final MyLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final days = level.streakDays;
    final lit = days == 0 ? 0 : (days - 1) % 7 + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.x3,
      children: [
        Row(
          spacing: Spacing.x2,
          children: [
            const Icon(Icons.local_fire_department, color: procapCoral),
            Expanded(child: Text(days > 0 ? l10n.streakDays(days) : l10n.noStreak, style: text.titleSmall?.copyWith(color: Colors.white))),
            if (level.longestDays > 0) Text(l10n.longestStreak(level.longestDays), style: text.bodySmall?.copyWith(color: procapCardHeadline)),
          ],
        ),
        ExcludeSemantics(
          child: Row(
            spacing: Spacing.x1,
            children: [
              for (var day = 1; day <= 7; day++)
                Expanded(
                  child: Container(
                    height: day == 7 ? 24 : 10,
                    decoration: BoxDecoration(
                      color: day <= lit ? (day == 7 ? procapAmber : procapCoral) : const Color(0x26FFFFFF),
                      border: day == 7 && lit < 7 ? Border.all(color: procapAmber.withValues(alpha: 0.7)) : null,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: day <= lit ? const [BoxShadow(color: Color(0x66FF7B5C), blurRadius: 8)] : null,
                    ),
                    // The 7th day carries the bonus.
                    child: day == 7
                        ? Center(child: Text('+50', style: text.labelSmall?.copyWith(fontFamily: procapMono, color: lit == 7 ? procapNavy : procapAmber)))
                        : null,
                  ),
                ),
            ],
          ),
        ),
        if (days > 0)
          Text(lit == 7 ? l10n.streakBonusEarned : l10n.streakBonusIn(7 - lit), style: text.bodySmall?.copyWith(color: procapCardHeadline)),
      ],
    );
  }
}
