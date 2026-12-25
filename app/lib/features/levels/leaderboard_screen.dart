import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/profile_photo.dart';
import 'level_path.dart';
import 'level_strip.dart';
import 'levels_repository.dart';
import '../../core/widgets/empty_state.dart';

/// Your city's top 50 by points, this week or of all time: the first three on a podium, the rest in a list, you
/// highlighted. Diamond players wear a star, the Diamond unlock. Worked out every hour on the server.
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  bool _allTime = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = cityLeaderboardProvider(_allTime);
    final me = ref.watch(authServiceProvider).currentUserId;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cityLeaderboard)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x8),
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l10n.leaderboardThisWeek), icon: const Icon(Icons.calendar_today_outlined)),
                ButtonSegment(value: true, label: Text(l10n.leaderboardAllTime), icon: const Icon(Icons.all_inclusive)),
              ],
              selected: {_allTime},
              onSelectionChanged: (choice) => setState(() => _allTime = choice.single),
            ),
            const SizedBox(height: Spacing.x4),
            ...switch (ref.watch(provider)) {
              AsyncValue(:final value?) when value.isEmpty => [EmptyState(icon: Icons.leaderboard_outlined, text: l10n.cityLeaderboardEmpty)],
              AsyncValue(:final value?) => [
                  _Podium(top: value.take(3).toList(), me: me),
                  const SizedBox(height: Spacing.x4),
                  for (final entry in value.skip(3)) _Row(entry: entry, isMe: entry.personId == me),
                  if (value.every((entry) => entry.personId != me)) _Note(l10n.leaderboardNotListed),
                ],
              AsyncValue(:final error?) => [
                  _Note(friendlyErrorMessage(error, l10n)),
                  Center(child: TextButton(onPressed: () => ref.invalidate(provider), child: Text(l10n.tryAgain))),
                ],
              _ => [const Skeleton(child: SkeletonBox(height: 200)), const SkeletonList(rows: 4)],
            },
            const SizedBox(height: Spacing.x4),
            Text(l10n.leaderboardUpdated, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Gold, silver and bronze for the first three places.
const _podiumColors = [Color(0xFF8A6500), Color(0xFF5E6B7A), Color(0xFF8C5A2B)];

/// Second, first and third side by side, the first highest.
class _Podium extends StatelessWidget {
  const _Podium({required this.top, required this.me});

  final List<LeaderboardEntry> top;
  final String? me;

  @override
  Widget build(BuildContext context) {
    final order = [if (top.length > 1) top[1], top[0], if (top.length > 2) top[2]];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final entry in order)
          Expanded(child: _Step(entry: entry, isMe: entry.personId == me, height: switch (entry.place) { 1 => 116.0, 2 => 84.0, _ => 64.0 })),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.entry, required this.isMe, required this.height});

  final LeaderboardEntry entry;
  final bool isMe;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final metal = _podiumColors[entry.place - 1];
    final first = entry.place == 1;
    return Semantics(
      container: true,
      button: true,
      label: '${l10n.leaderboardPlace(entry.place)}, ${isMe ? l10n.youLabel : entry.fullName}, ${l10n.pointsCount(entry.points)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push('/profile/people/${entry.personId}'),
        borderRadius: BorderRadius.circular(Radii.card),
        child: Column(
          children: [
            if (first) Icon(Icons.emoji_events, color: metal, size: 30),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(shape: BoxShape.circle, color: metal, boxShadow: [BoxShadow(color: metal.withValues(alpha: 0.4), blurRadius: 12)]),
              child: ProfileAvatar(photoPath: entry.photoPath, radius: first ? 38 : 30),
            ),
            const SizedBox(height: Spacing.x2),
            Text(isMe ? l10n.youLabel : entry.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
            Text(l10n.pointsCount(entry.points), style: theme.textTheme.bodySmall),
            const SizedBox(height: Spacing.x2),
            Container(
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: Spacing.x1),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: Spacing.x2),
              decoration: BoxDecoration(
                color: metal,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.container)),
              ),
              child: Text('${entry.place}', style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.isMe});

  final LeaderboardEntry entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.x2),
      child: Card(
        margin: EdgeInsets.zero,
        color: isMe ? theme.colorScheme.primaryContainer : null,
        child: ListTile(
          onTap: () => context.push('/profile/people/${entry.personId}'),
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Spacing.x3,
            children: [
              SizedBox(width: 26, child: Text('${entry.place}', textAlign: TextAlign.center, style: theme.textTheme.titleMedium)),
              ProfileAvatar(photoPath: entry.photoPath, radius: 20),
            ],
          ),
          title: Row(
            children: [
              Flexible(child: Text(isMe ? l10n.youLabel : entry.fullName, maxLines: 1, overflow: TextOverflow.ellipsis)),
              // The Diamond unlock: a star on the city leaderboard.
              if (entry.level == levelStarts.length) Padding(
                padding: const EdgeInsets.only(left: Spacing.x1),
                child: Icon(Icons.star, size: 18, color: levelColors.last, semanticLabel: l10n.levelName('6')),
              ),
            ],
          ),
          subtitle: Text(l10n.pointsCount(entry.points)),
          trailing: LevelBadge(level: entry.level, size: 32),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(Spacing.x4), child: Text(text, textAlign: TextAlign.center));
}
