import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'badge_grid.dart';
import 'level_hero.dart';
import 'level_path.dart';
import 'level_strip.dart';
import 'levels_repository.dart';
import 'points_history_screen.dart';

/// Levels, from your profile: where you stand, the road through the six levels, your badges, how to earn points and
/// your latest points, with See all for the rest.
/// How many of the latest points show here before See all.
const _shownPoints = 5;

class LevelsScreen extends ConsumerWidget {
  const LevelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final level = ref.watch(myLevelProvider);
    final history = ref.watch(pointsHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.levelsTitle)),
      body: RefreshIndicator(
        onRefresh: () {
          ref.invalidate(pointsHistoryProvider);
          ref.invalidate(myBadgesProvider);
          return ref.refresh(myLevelProvider.future).then((_) {}, onError: (_) {});
        },
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(Spacing.x4),
              sliver: SliverList.list(
                children: [
                  switch (level) {
                    AsyncValue(:final value?) => LevelHero(level: value),
                    AsyncValue(:final error?) => _Retry(error: error, onRetry: () => ref.invalidate(myLevelProvider)),
                    _ => const Skeleton(child: SkeletonBox(height: 300)),
                  },
                  const SizedBox(height: Spacing.x3),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => context.push('/profile/levels/leaderboard'),
                    icon: const Icon(Icons.leaderboard_outlined),
                    label: Text(l10n.cityLeaderboard),
                  ),
                  const SizedBox(height: Spacing.x6),
                  _Heading(l10n.allLevels, Icons.route_outlined, procapAmber),
                  LevelPath(level: level.value),
                  const SizedBox(height: Spacing.x6),
                  _Heading(l10n.badgesTitle, Icons.military_tech_outlined, procapViolet),
                  switch (ref.watch(myBadgesProvider)) {
                    AsyncValue(:final value?) => _Card(children: [BadgeGrid(earned: value)]),
                    AsyncValue(:final error?) => _Retry(error: error, onRetry: () => ref.invalidate(myBadgesProvider)),
                    _ => const Skeleton(child: SkeletonBox(height: 160)),
                  },
                  const SizedBox(height: Spacing.x6),
                  _Heading(l10n.howToEarn, Icons.emoji_events_outlined, procapCoral),
                  _Card(
                    children: [
                      _EarnRow(icon: Icons.edit_note, tint: procapAmber, text: l10n.earnByPosting),
                      _EarnRow(icon: Icons.favorite_border, tint: procapPink, text: l10n.earnByLikes),
                      _EarnRow(icon: Icons.sports_esports_outlined, tint: procapViolet, text: l10n.earnByGames),
                      _EarnRow(icon: Icons.local_fire_department_outlined, tint: procapCoral, text: l10n.earnByStreak),
                      _EarnRow(icon: Icons.group_add_outlined, tint: procapMint, text: l10n.earnByTeam),
                    ],
                  ),
                  const SizedBox(height: Spacing.x6),
                  _Heading(l10n.pointsHistory, Icons.history, procapMint),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
              sliver: SliverToBoxAdapter(
                child: switch (history) {
                  // The latest five; See all opens the whole list.
                  AsyncValue(:final value?) when value.items.isNotEmpty => Column(
                      spacing: Spacing.x3,
                      children: [
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: Spacing.x2),
                            child: Column(
                              children: [
                                for (final (index, event) in value.items.take(_shownPoints).indexed) ...[
                                  if (index > 0) const Divider(height: 1, indent: 72),
                                  PointsHistoryRow(event: event),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (value.items.length > _shownPoints || value.hasMore)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                            onPressed: () => context.push('/profile/levels/points'),
                            icon: const Icon(Icons.history),
                            label: Text(l10n.seeAllPoints),
                          ),
                      ],
                    ),
                  AsyncValue(hasValue: true) => _Note(l10n.noPointsYet),
                  AsyncValue(:final error?) => _Retry(error: error, onRetry: () => ref.invalidate(pointsHistoryProvider)),
                  _ => const SkeletonList(rows: 3),
                },
              ),
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: Spacing.x8)),
          ],
        ),
      ),
    );
  }
}

class _EarnRow extends StatelessWidget {
  const _EarnRow({required this.icon, required this.tint, required this.text});

  final IconData icon;
  final Color tint;
  final String text;

  @override
  Widget build(BuildContext context) => ListTile(contentPadding: EdgeInsets.zero, leading: IconBubble(icon: icon, tint: tint), title: Text(text));
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.x4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, this.icon, this.tint);

  final String text;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.x3),
        child: Row(
          spacing: Spacing.x2,
          children: [
            IconBubble(icon: icon, size: 32, tint: tint),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: Spacing.x6), child: Text(text, textAlign: TextAlign.center));
}

class _Retry extends StatelessWidget {
  const _Retry({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
        TextButton(onPressed: onRetry, child: Text(l10n.tryAgain)),
      ],
    );
  }
}
