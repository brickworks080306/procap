import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/setup_status.dart';
import '../profile/profile_providers.dart';
import '../sharing/share_card.dart';
import '../sharing/share_card_screen.dart';
import 'badge_grid.dart';
import 'levels_repository.dart';

/// Celebrates new badges and level-ups wherever the person is. The server awards them as a side effect of posting or
/// playing, so this checks a second after each move between screens and when the app comes back to the front, then
/// shows each new one and marks them seen. Of several new levels at once only the highest is shown.
class BadgeCelebrations extends ConsumerStatefulWidget {
  const BadgeCelebrations({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BadgeCelebrations> createState() => _BadgeCelebrationsState();
}

class _BadgeCelebrationsState extends ConsumerState<BadgeCelebrations> {
  Timer? _wait;
  bool _showing = false;
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(onResume: _checkSoon);
  late final _router = ref.read(routerProvider);

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _router.routerDelegate.addListener(_checkSoon);
    _checkSoon();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _router.routerDelegate.removeListener(_checkSoon);
    _lifecycle.dispose();
    super.dispose();
  }

  /// Waits a second, so quick taps through several screens make one check.
  void _checkSoon() {
    _wait?.cancel();
    _wait = Timer(const Duration(seconds: 1), _celebrateNewBadges);
  }

  Future<void> _celebrateNewBadges() async {
    if (_showing || ref.read(setupStatusProvider).value != SetupStatus.complete) return;
    final repository = ref.read(levelsRepositoryProvider);
    final List<EarnedBadge> badges;
    try {
      badges = await repository.badges();
    } catch (_) {
      return; // Nothing is lost: the badges stay new and the next check celebrates them.
    }
    final fresh = badges.where((badge) => !badge.seen).toList();
    final navigator = _router.routerDelegate.navigatorKey.currentContext;
    if (fresh.isEmpty || !mounted || navigator == null || !navigator.mounted) return;

    _showing = true;
    final levels = fresh.where((badge) => badge.badge.level != null).toList();
    final toShow = [if (levels.isNotEmpty) levels.reduce((a, b) => a.badge.level! > b.badge.level! ? a : b), ...fresh.where((badge) => badge.badge.level == null)];
    for (final badge in toShow) {
      if (!navigator.mounted) break;
      await showBadgeCelebration(navigator, badge);
    }
    try {
      await repository.markBadgesSeen();
    } catch (_) {
      // Shown again next time; better twice than never.
    }
    if (!mounted) return;
    ref.invalidate(myBadgesProvider);
    ref.invalidate(myLevelProvider);
    _showing = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The full-screen moment for one badge or level: the medal, what it is, Share (a card for WhatsApp Status) and Done.
Future<void> showBadgeCelebration(BuildContext context, EarnedBadge badge) => showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppLocalizations.of(context).celebrationDone,
      barrierColor: Colors.black54,
      pageBuilder: (context, _, _) => _Celebration(badge: badge),
    );

class _Celebration extends ConsumerWidget {
  const _Celebration({required this.badge});

  final EarnedBadge badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final level = badge.badge.level;
    final name = level != null ? l10n.levelName('$level') : l10n.badgeName(badge.badge.name);
    final detail = switch (badge) {
      _ when level != null => [l10n.levelNumber(level), l10n.levelUnlocks('$level')].join('\n'),
      EarnedBadge(:final number?) => l10n.foundingMemberNumber(number),
      _ => l10n.badgeHowTo(badge.badge.name),
    };
    final me = ref.watch(myProfileProvider).value;
    final still = MediaQuery.disableAnimationsOf(context);
    // Scrolls on a short phone or at a large text size.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.x6),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(Spacing.x6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: still ? 1 : 0.4, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                  child: BadgeMedal(kind: badge.badge, size: 112),
                ),
                const SizedBox(height: Spacing.x4),
                Semantics(
                  liveRegion: true,
                  child: Text(level != null ? l10n.levelUpHeadline(name) : l10n.newBadgeHeadline, textAlign: TextAlign.center, style: text.headlineSmall),
                ),
                if (level == null) Text(name, textAlign: TextAlign.center, style: text.titleLarge),
                const SizedBox(height: Spacing.x2),
                Text(detail, textAlign: TextAlign.center, style: text.bodyLarge),
                const SizedBox(height: Spacing.x6),
                if (me case final me? when me.shareCode != null)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    icon: const Icon(Icons.ios_share_outlined),
                    label: Text(l10n.shareButton),
                    onPressed: () => showShareCard(
                      context,
                      ShareCard.badge(
                        name: me.fullName,
                        shareCode: me.shareCode!,
                        badgeName: name,
                        subjectId: badge.badge.id,
                        photoPath: me.photoPath,
                        rank: level != null ? l10n.levelNumber(level) : null,
                      ),
                    ),
                  ),
                TextButton.icon(
                  style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  icon: const Icon(Icons.check),
                  label: Text(l10n.celebrationDone),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
