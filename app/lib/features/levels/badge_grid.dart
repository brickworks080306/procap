import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'level_strip.dart';
import 'levels_repository.dart';

/// Every ordinary badge on the Levels screen: earned ones as real-looking medals, the rest faded with how to earn them. Level
/// badges are left out; the road above shows those.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.earned});

  final List<EarnedBadge> earned;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    // Tiles three to a row that grow with their text, so large text sizes and Hindi still fit.
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: Spacing.x2,
        runSpacing: Spacing.x4,
        children: [
          for (final kind in BadgeKind.values.where((kind) => kind.level == null))
            Builder(builder: (context) {
              final mine = earned.where((badge) => badge.badge == kind).firstOrNull;
              final detail = switch (mine) {
                EarnedBadge(:final number?) => l10n.foundingMemberNumber(number),
                EarnedBadge() => null,
                null => l10n.badgeHowTo(kind.name),
              };
              return SizedBox(
                width: (constraints.maxWidth - 2 * Spacing.x2) / 3,
                child: Semantics(
                  container: true,
                  child: Column(
                    spacing: Spacing.x1,
                    children: [
                      BadgeMedal(kind: kind, earned: mine != null),
                      Text(l10n.badgeName(kind.name), textAlign: TextAlign.center, style: text.labelLarge),
                      if (mine == null) Text(l10n.badgeLocked, textAlign: TextAlign.center, style: text.labelSmall),
                      if (detail != null) Text(detail, textAlign: TextAlign.center, style: text.bodySmall),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// A badge's medal: a picture of struck metal and enamel (drawn by tool/make_badges.py); a level badge shows its
/// number. Grey and faded until earned.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({super.key, required this.kind, this.earned = true, this.size = 72});

  final BadgeKind kind;
  final bool earned;
  final double size;

  static const _pictures = {
    BadgeKind.foundingMember: 'founding_member',
    BadgeKind.firstPost: 'first_post',
    BadgeKind.likedPost: 'liked_post',
    BadgeKind.streak7: 'streak_7',
    BadgeKind.streak30: 'streak_30',
    BadgeKind.games10: 'games_10',
  };

  @override
  Widget build(BuildContext context) {
    if (kind.level case final level?) return LevelBadge(level: level, size: size);
    final picture = Image.asset(
      'assets/badges/${_pictures[kind]}.webp',
      width: size,
      height: size,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (!earned) {
      return Opacity(
        opacity: 0.45,
        child: ColorFiltered(colorFilter: ColorFilter.saturation(0), child: picture),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: size * 0.12, offset: Offset(0, size * 0.06))],
      ),
      child: picture,
    );
  }
}
