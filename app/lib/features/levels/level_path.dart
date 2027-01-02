import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_photo.dart';
import '../profile/profile_providers.dart';
import 'level_road.dart';
import 'level_strip.dart';
import 'levels_repository.dart';

/// The level thresholds, as in the levels table. Shown on the road; the server decides the level itself.
const levelStarts = [0, 200, 600, 1500, 4000, 10000];

/// Each level's colour for rings, text and labels, after its medal (Naya Saathi emerald, then bronze, silver, gold, platinum violet, diamond cyan): none of
/// them the app's blue, so medals stand out on it. The same in light and dark mode, as a medal is; dark enough for
/// white text on top.
const levelColors = [Color(0xFF2E7D5B), Color(0xFF8C5A2B), Color(0xFF5E6B7A), Color(0xFF8A6500), Color(0xFF6B4FA0), Color(0xFF0E7C93)];

/// The six levels as stops on a winding road across a survey map, first at the top. The road is in colour as far
/// as you have come, part of the way to the next stop, and faded beyond. Each stop is its medal, with a signboard
/// beside it; your stop wears a progress ring and your photo.
class LevelPath extends ConsumerWidget {
  const LevelPath({super.key, required this.level});

  /// Null while loading: the road is drawn with nothing reached yet.
  final MyLevel? level;

  static const _rowHeight = 176.0;
  static const _node = 72.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = level?.level ?? 0;
    final double travelled = switch (level) {
      final level? => level.level - 1 + (level.nextMin == null ? 0.0 : level.progress),
      null => 0.0,
    };
    final photoPath = ref.watch(myProfileProvider).value?.photoPath;
    final mapColour = theme.cardTheme.color ?? colors.surface;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: mapColour,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        final centres = [
          for (var index = 0; index < levelStarts.length; index++)
            Offset(width * (index.isEven ? 0.2 : 0.8), _rowHeight * index + _rowHeight / 2),
        ];
        return SizedBox(
          height: _rowHeight * levelStarts.length,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: SurveyGrid(colors.outlineVariant))),
              Positioned.fill(
                child: CustomPaint(
                  painter: RoadPainter(
                    centres: centres,
                    travelled: travelled,
                    // The road you have travelled is gold, warming to coral, against the blue map.
                    done: const [procapAmber, procapCoral],
                    ahead: Color.alphaBlend(colors.primary.withValues(alpha: 0.14), mapColour),
                    shoulder: mapColour,
                  ),
                ),
              ),
              for (final (index, centre) in centres.indexed) ...[
                Positioned(
                  left: centre.dx - _node / 2,
                  top: centre.dy - _node / 2,
                  child: _Stop(
                    level: index + 1,
                    reached: index + 1 <= current,
                    progress: index + 1 == current ? level?.progress : null,
                    photoPath: index + 1 == current ? photoPath : null,
                  ),
                ),
                Positioned(
                  top: centre.dy - _rowHeight / 2,
                  height: _rowHeight,
                  left: index.isEven ? centre.dx + _node / 2 + Spacing.x4 : Spacing.x3,
                  right: index.isEven ? Spacing.x3 : width - centre.dx + _node / 2 + Spacing.x4,
                  // Centred on the stop; a long signboard (large text, Hindi) may reach into the next row rather than clip.
                  child: OverflowBox(
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: _Signboard(level: index + 1, current: current, myLevel: level),
                  ),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}

/// A stop: the level's medal, ringed in the map's colour once reached, plain grey with a lock before. Your stop has a
/// ring that fills towards the next level and your photo on its edge.
class _Stop extends StatelessWidget {
  const _Stop({required this.level, required this.reached, this.progress, this.photoPath});

  final int level;
  final bool reached;
  final double? progress;
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metal = levelColors[level - 1];
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: LevelPath._node,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (progress case final progress?)
              SizedBox.square(
                dimension: LevelPath._node + 18,
                child: CircularProgressIndicator(value: progress, strokeWidth: 6, strokeCap: StrokeCap.round, color: metal, backgroundColor: metal.withValues(alpha: 0.2)),
              ),
            // A faded medal lets its background through, so the road must not show behind it.
            if (!reached) CircleAvatar(radius: LevelPath._node / 2, backgroundColor: Theme.of(context).cardTheme.color ?? colors.surface),
            LevelBadge(level: level, size: LevelPath._node, locked: !reached),
            if (!reached)
              Positioned(
                right: -4,
                bottom: -4,
                child: CircleAvatar(radius: 14, backgroundColor: colors.surface, child: Icon(Icons.lock, size: 15, color: colors.outline)),
              ),
            if (progress != null)
              Positioned(
                right: -12,
                bottom: -10,
                child: DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: colors.surface, width: 3)),
                  child: ProfileAvatar(photoPath: photoPath, radius: 17),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Beside each stop, a signboard: the level's number and name, where it starts (or for your stop how far to the
/// next), and what it opens. Your level's board is edged in its metal and says "You are here".
class _Signboard extends StatelessWidget {
  const _Signboard({required this.level, required this.current, required this.myLevel});

  final int level;
  final int current;
  final MyLevel? myLevel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final reached = level <= current;
    final here = level == current && myLevel != null;
    final muted = colors.onSurfaceVariant;
    final metal = levelColors[level - 1];
    // The metal as text: itself on a light board, lightened on a dark one.
    final metalText = theme.brightness == Brightness.light ? metal : Color.lerp(metal, Colors.white, 0.55)!;
    final status = level == current ? l10n.yourLevelNow : (reached ? l10n.levelReached : l10n.badgeLocked);
    return Semantics(
      container: true,
      label: '${l10n.levelNumber(level)}, ${l10n.levelName('$level')}, ${l10n.levelStartsAt(levelStarts[level - 1])}, $status. ${l10n.levelUnlocks('$level')}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(Spacing.x3, Spacing.x2 + 2, Spacing.x3, Spacing.x3),
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? colors.surface,
          borderRadius: BorderRadius.circular(Radii.container + 2),
          border: Border.all(color: here ? metalText : colors.outlineVariant, width: here ? 2 : 1),
          boxShadow: [BoxShadow(color: (here ? metal : procapNavy).withValues(alpha: here ? 0.28 : 0.08), blurRadius: here ? 18 : 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.levelNumber(level).toUpperCase(),
                      style: text.labelSmall?.copyWith(fontFamily: procapMono, letterSpacing: 1.2, color: reached ? metalText : muted)),
                ),
                if (here)
                  DecoratedBox(
                    decoration: BoxDecoration(color: metal, borderRadius: BorderRadius.circular(99)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.x2, vertical: 2),
                      child: Text(l10n.yourLevelNow, style: text.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  )
                else if (reached)
                  Icon(Icons.check_circle, size: 16, color: metalText),
              ],
            ),
            Text(l10n.levelName('$level'), style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: reached ? null : muted)),
            Text(here ? nextLevelLine(l10n, myLevel!) : l10n.levelStartsAt(levelStarts[level - 1]),
                style: text.bodySmall?.copyWith(color: here ? colors.onSurface : muted, fontWeight: here ? FontWeight.w600 : null)),
            const SizedBox(height: Spacing.x1 + 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Spacing.x1,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(reached ? Icons.lock_open : Icons.lock_outline, size: 14, color: reached ? metalText : muted),
                ),
                Expanded(child: Text(l10n.levelUnlocks('$level'), maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: muted))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
