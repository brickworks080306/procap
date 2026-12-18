import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/friendly_error_message.dart';
import '../../core/paged_list.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../levels/level_path.dart';
import '../levels/person_level.dart';
import '../profile/city.dart';
import 'insights_charts.dart';
import 'insights_repository.dart';
import 'post_insights_sheet.dart';

final topPostsProvider = FutureProvider.autoDispose.family<List<TopPost>, int>(
  (ref, days) => ref.read(insightsRepositoryProvider).topPosts(days),
);
final audienceProvider = FutureProvider.autoDispose.family<List<AudienceGroup>, int>(
  (ref, days) => ref.read(insightsRepositoryProvider).audience(days),
);
final visitorsProvider = AsyncNotifierProvider.autoDispose<VisitorsController, PagedList<ProfileVisitor>>(VisitorsController.new);

class VisitorsController extends PagedListController<ProfileVisitor> {
  @override
  int get pageSize => visitorsPageSize;

  @override
  Future<List<ProfileVisitor>> fetchPage(ProfileVisitor? after) => ref.read(insightsRepositoryProvider).visitors(after: after);
}

/// A section heading and its body, or a short line while it loads or fails.
Widget _section<T>(BuildContext context, String title, AsyncValue<T> value, Widget Function(T value) body) {
  final l10n = AppLocalizations.of(context);
  return Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(Spacing.x4),
      child: Column(
        // Full width even when the body is one short line, so the cards line up on a wide screen.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Spacing.x3),
          switch (value) {
            AsyncValue(:final value?) => body(value),
            AsyncValue(:final error?) => Text(friendlyErrorMessage(error, l10n)),
            _ => const SkeletonList(rows: 3),
          },
        ],
      ),
    ),
  );
}

class TopPostsSection extends ConsumerWidget {
  const TopPostsSection({super.key, required this.days});

  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return _section(context, l10n.insightsTopPosts, ref.watch(topPostsProvider(days)), (posts) {
      if (posts.isEmpty) return Text(l10n.insightsTopPostsEmpty);
      final most = posts.fold(1, (best, post) => post.reached > best ? post.reached : best);
      return Column(
        children: [
          for (final (rank, post) in posts.indexed)
            InkWell(
              borderRadius: BorderRadius.circular(Radii.container),
              onTap: () => showPostInsights(context, post.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacing.x2),
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        post.photoUrl == null
                            ? Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: insightColors[rank % insightColors.length].withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(Radii.container),
                                ),
                                child: const Icon(Icons.notes_outlined),
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(Radii.container),
                                child: Image.network(post.photoUrl!, width: 52, height: 52, fit: BoxFit.cover, cacheWidth: 156),
                              ),
                        Positioned(
                          left: -6,
                          top: -6,
                          child: CircleAvatar(
                            radius: 11,
                            backgroundColor: insightColors[rank % insightColors.length],
                            child: Text('${rank + 1}', style: text.labelSmall?.copyWith(color: procapNavy, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: Spacing.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(post.body?.isNotEmpty == true ? post.body! : l10n.insightsPhotoPost, maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: Spacing.x1),
                          ColourBar(fraction: post.reached / most, color: insightColors[rank % insightColors.length], height: 8),
                          const SizedBox(height: Spacing.x1),
                          Text(l10n.insightsTopPostLine(post.reached, post.likes, post.comments, post.shares), style: text.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

class AudienceSection extends ConsumerWidget {
  const AudienceSection({super.key, required this.days});

  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return _section(context, l10n.insightsAudience, ref.watch(audienceProvider(days)), (groups) {
      if (groups.isEmpty) return Text(l10n.insightsAudienceEmpty);
      final cities = groups.where((g) => g.isCity).toList();
      final levels = groups.where((g) => !g.isCity).toList();
      final levelTotal = levels.fold(0, (sum, group) => sum + group.people);
      String cityName(AudienceGroup group) => cityLabel(group.label, l10n) ?? l10n.cityOther;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cities.isNotEmpty) ...[
            Text(l10n.insightsCities, style: text.titleSmall),
            const SizedBox(height: Spacing.x2),
            Row(
              children: [
                DonutChart(
                  values: [for (final city in cities) city.people],
                  colors: insightColors,
                  centre: ExcludeSemantics(child: Icon(Icons.location_city, size: 32, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
                const SizedBox(width: Spacing.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, city) in cities.indexed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: Spacing.x1),
                          child: Row(
                            children: [
                              CircleAvatar(radius: 6, backgroundColor: insightColors[index % insightColors.length]),
                              const SizedBox(width: Spacing.x2),
                              Expanded(child: Text('${cityName(city)} · ${l10n.insightsPeople(city.people)}')),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.x4),
          ],
          if (levels.isNotEmpty) ...[
            Text(l10n.insightsLevels, style: text.titleSmall),
            for (final group in levels)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacing.x1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${l10n.levelName(group.label)} · ${l10n.insightsPeople(group.people)}'),
                    const SizedBox(height: Spacing.x1),
                    ColourBar(
                      fraction: group.people / levelTotal,
                      color: levelColors[((int.tryParse(group.label) ?? 1) - 1).clamp(0, levelColors.length - 1)],
                    ),
                  ],
                ),
              ),
          ],
        ],
      );
    });
  }
}

/// Who visited: names only when the person shows their own name when visiting, and only of visitors who show theirs.
class VisitorsSection extends ConsumerWidget {
  const VisitorsSection({super.key, required this.summary});

  final InsightsSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    if (!summary.showsNames) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.insightsVisitors, style: text.titleMedium),
          const SizedBox(height: Spacing.x2),
          Text(l10n.insightsVisitorsHidden(summary.privateVisitors)),
          const SizedBox(height: Spacing.x2),
          OutlinedButton.icon(
            onPressed: () => context.push('/profile/privacy'),
            icon: const Icon(Icons.visibility_outlined),
            label: Text(l10n.insightsShowMyName),
          ),
        ],
      );
    }
    final dateFormat = DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());
    return _section(context, l10n.insightsVisitors, ref.watch(visitorsProvider), (page) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (page.items.isEmpty && summary.privateVisitors == 0) Text(l10n.insightsVisitorsEmpty),
          for (final visitor in page.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 56,
              leading: LevelPhoto(personId: visitor.id, name: visitor.fullName, photoPath: visitor.avatarPath),
              title: Text(visitor.fullName),
              subtitle: Text([?cityLabel(visitor.city, l10n), dateFormat.format(visitor.visitedAt.toLocal())].join(' · ')),
              onTap: () => context.push('/people/${visitor.id}'),
            ),
          if (page.items.isNotEmpty)
            LoadMoreFooter(hasMore: page.hasMore, error: page.loadMoreError, onLoadMore: ref.read(visitorsProvider.notifier).loadMore),
          if (summary.privateVisitors > 0) Text(l10n.insightsPrivateVisitors(summary.privateVisitors), style: text.bodyMedium),
        ],
      );
    });
  }
}
