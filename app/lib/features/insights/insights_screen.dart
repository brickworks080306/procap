import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'insights_charts.dart';
import 'insights_repository.dart';
import 'insights_sections.dart';

final insightsSummaryProvider = FutureProvider.autoDispose.family<InsightsSummary, int>(
  (ref, days) => ref.read(insightsRepositoryProvider).summary(days),
);
final insightsTrendProvider = FutureProvider.autoDispose.family<List<InsightsDay>, int>(
  (ref, days) => ref.read(insightsRepositoryProvider).trend(days),
);

/// Which tile the trend bars follow.
enum InsightsTile { visits, reached, engagement, followers }

/// The person's own insights: how many people saw them and their posts, over 7, 30 or 90 days.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int _days = insightPeriods.first;
  InsightsTile _tile = InsightsTile.visits;

  Future<void> _refresh() async {
    ref
      ..invalidate(insightsSummaryProvider(_days))
      ..invalidate(insightsTrendProvider(_days))
      ..invalidate(topPostsProvider(_days))
      ..invalidate(audienceProvider(_days))
      ..invalidate(visitorsProvider);
    await ref.read(insightsSummaryProvider(_days).future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(insightsSummaryProvider(_days));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.insights)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x4),
          children: [
            _Header(days: _days, views: summary.value?.postViews, onDays: (days) => setState(() => _days = days)),
            const SizedBox(height: Spacing.x4),
            switch (summary) {
              AsyncValue(:final value?) => _Summary(
                  summary: value,
                  days: _days,
                  tile: _tile,
                  onTile: (tile) => setState(() => _tile = tile),
                ),
              AsyncValue(:final error?) => Column(
                  children: [
                    Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
                    TextButton(onPressed: _refresh, child: Text(l10n.tryAgain)),
                  ],
                ),
              _ => const Skeleton(child: SkeletonBox(height: 220)),
            },
          ],
        ),
      ),
    );
  }
}

/// The navy banner on top: the period to look at and the post views in it, in big type.
class _Header extends StatelessWidget {
  const _Header({required this.days, required this.views, required this.onDays});

  final int days;
  final int? views;
  final ValueChanged<int> onDays;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Spacing.x4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [procapNavyGlow, procapNavy]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final period in insightPeriods)
                Expanded(
                  child: Padding(
                  padding: EdgeInsets.only(right: period == insightPeriods.last ? 0 : Spacing.x2),
                  child: Semantics(
                    selected: period == days,
                    button: true,
                    child: Material(
                      color: period == days ? procapIce : Colors.transparent,
                      shape: StadiumBorder(side: BorderSide(color: period == days ? procapIce : procapCardLabel)),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => onDays(period),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: Spacing.x1),
                          alignment: Alignment.center,
                          child: Text(
                            l10n.insightsDays(period),
                            style: text.labelLarge?.copyWith(color: period == days ? procapNavy : procapCardHeadline),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
            ],
          ),
          const SizedBox(height: Spacing.x4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      views == null ? '–' : NumberFormat.decimalPattern('en_IN').format(views),
                      style: text.displaySmall?.copyWith(color: procapCardHeadline, fontWeight: FontWeight.w700),
                    ),
                    Text(l10n.insightsViews, style: text.titleSmall?.copyWith(color: procapCardLabel)),
                  ],
                ),
              ),
              const ExcludeSemantics(child: Icon(Icons.auto_graph, size: 56, color: procapAmber)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.summary, required this.days, required this.tile, required this.onTile});

  final InsightsSummary summary;
  final int days;
  final InsightsTile tile;
  final ValueChanged<InsightsTile> onTile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern('en_IN');
    String change(int now, int before) {
      if (now == before) return l10n.insightsSame(days);
      if (before <= 0) return l10n.insightsUp(100, days);
      final percent = ((now - before).abs() * 100 / before.abs()).round();
      return now > before ? l10n.insightsUp(percent, days) : l10n.insightsDown(percent, days);
    }

    Widget tileCard(InsightsTile which, IconData icon, String label, String value, String note, int direction) {
      final color = insightColors[which.index];
      final selected = which == tile;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.x1),
          child: Material(
            color: color.withValues(alpha: selected ? 0.28 : 0.12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.card),
              side: BorderSide(color: selected ? color : Colors.transparent, width: 2),
            ),
            child: InkWell(
              customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
              onTap: () => onTile(which),
              child: Semantics(
                selected: selected,
                button: true,
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(radius: 18, backgroundColor: color, child: Icon(icon, size: 20, color: procapNavy)),
                      const SizedBox(height: Spacing.x2),
                      Text(value, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                      Text(label, style: text.bodyMedium),
                      const SizedBox(height: Spacing.x2),
                      ChangePill(text: note, direction: direction),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final trend = ref.watch(insightsTrendProvider(days)).value ?? const [];
    int dayValue(InsightsDay day) => switch (tile) {
          InsightsTile.visits => day.profileVisits,
          InsightsTile.reached => day.postViews,
          InsightsTile.engagement => day.engagement,
          InsightsTile.followers => day.followersNet,
        };
    final values = [for (final day in trend) dayValue(day)];
    final bestDay = values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
    final perDay = tile == InsightsTile.reached ? l10n.insightsViewsPerDay : l10n.insightsPerDay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tileCard(InsightsTile.visits, Icons.person_search_outlined, l10n.insightsProfileVisits,
                number.format(summary.profileVisits), change(summary.profileVisits, summary.previousProfileVisits),
                summary.profileVisits.compareTo(summary.previousProfileVisits)),
            tileCard(InsightsTile.reached, Icons.campaign_outlined, l10n.insightsReached,
                summary.reached == null ? '–' : number.format(summary.reached),
                summary.reached == null ? l10n.insightsReachSoon : change(summary.postViews, summary.previousPostViews),
                summary.reached == null ? 0 : summary.postViews.compareTo(summary.previousPostViews)),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tileCard(InsightsTile.engagement, Icons.favorite_outline, l10n.insightsEngagement,
                number.format(summary.engagement), change(summary.engagement, summary.previousEngagement),
                summary.engagement.compareTo(summary.previousEngagement)),
            tileCard(InsightsTile.followers, Icons.group_add_outlined, l10n.insightsFollowers,
                number.format(summary.followersNet), change(summary.followersNet, summary.previousFollowersNet),
                summary.followersNet.compareTo(summary.previousFollowersNet)),
          ],
        ),
        const SizedBox(height: Spacing.x4),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(Spacing.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(perDay, style: text.titleMedium)),
                    if (values.isNotEmpty) ChangePill(text: l10n.insightsBestDay(number.format(bestDay)), direction: 0),
                  ],
                ),
                const SizedBox(height: Spacing.x3),
                TrendChart(
                  values: values,
                  color: insightColors[tile.index],
                  label: '$perDay. ${l10n.insightsBestDay(number.format(bestDay))}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Spacing.x6),
        TopPostsSection(days: days),
        const SizedBox(height: Spacing.x6),
        AudienceSection(days: days),
        const SizedBox(height: Spacing.x6),
        VisitorsSection(summary: summary),
      ],
    );
  }
}
