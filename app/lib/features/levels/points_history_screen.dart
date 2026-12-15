import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'level_strip.dart';
import 'levels_repository.dart';

/// Every point you earned, newest first, a page at a time; opened from See all on Levels.
class PointsHistoryScreen extends ConsumerWidget {
  const PointsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pointsHistory)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(pointsHistoryProvider.future).then((_) {}, onError: (_) {}),
        child: switch (ref.watch(pointsHistoryProvider)) {
          AsyncValue(:final value?) when value.items.isNotEmpty => ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: Spacing.x2),
              itemCount: value.items.length + 1,
              separatorBuilder: (context, index) => index < value.items.length - 1 ? const Divider(height: 1, indent: 72) : const SizedBox.shrink(),
              itemBuilder: (context, index) => index == value.items.length
                  ? LoadMoreFooter(hasMore: value.hasMore, error: value.loadMoreError, onLoadMore: ref.read(pointsHistoryProvider.notifier).loadMore)
                  : PointsHistoryRow(event: value.items[index]),
            ),
          AsyncValue(hasValue: true) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [Text(l10n.noPointsYet, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge)],
            ),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
                TextButton(onPressed: () => ref.invalidate(pointsHistoryProvider), child: Text(l10n.tryAgain)),
              ],
            ),
          _ => const SkeletonList(rows: 8),
        },
      ),
    );
  }
}

/// The gained-points pill: deep green with white by day, [procapMint] with near-black by night.
const _gainDay = Color(0xFF17805F);
const _onGainNight = Color(0xFF062A1E);

/// The icon and colour each kind of points shows in the history, as in How to earn.
const _sourceIcons = {
  PointSource.post: (Icons.edit_note, procapAmber),
  PointSource.postRemoved: (Icons.remove_circle_outline, procapLockedDay),
  PointSource.postLiked: (Icons.favorite_border, procapPink),
  PointSource.gameLevel: (Icons.sports_esports_outlined, procapViolet),
  PointSource.streakDay: (Icons.local_fire_department_outlined, procapCoral),
  PointSource.streakWeek: (Icons.whatshot, procapCoral),
  PointSource.teamMember: (Icons.group_add_outlined, procapMint),
};

/// One line of points history: what earned them, when, and the points in a pill.
class PointsHistoryRow extends StatelessWidget {
  const PointsHistoryRow({super.key, required this.event});

  final PointEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colors = Theme.of(context).colorScheme;
    final gained = event.points > 0;
    final light = Theme.of(context).brightness == Brightness.light;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
      leading: IconBubble(icon: _sourceIcons[event.source]!.$1, tint: _sourceIcons[event.source]!.$2),
      title: Text(l10n.pointSource(event.source.name)),
      subtitle: Text(DateFormat.yMMMd(locale).add_jm().format(event.createdAt.toLocal())),
      // A pill, green for points gained and the error colour for points taken back.
      trailing: DecoratedBox(
        decoration: BoxDecoration(color: gained ? (light ? _gainDay : procapMint) : colors.errorContainer, borderRadius: BorderRadius.circular(99)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x1),
          child: Text(
            gained ? '+${event.points}' : '${event.points}',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: gained ? (light ? Colors.white : _onGainNight) : colors.onErrorContainer, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
