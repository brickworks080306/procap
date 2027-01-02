import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'insights_repository.dart';
import 'insights_sections.dart';
import 'insights_stage.dart';
import 'trend_sections.dart';

final insightsSummaryProvider = FutureProvider.autoDispose.family<InsightsSummary, int>(
  (ref, days) => ref.read(insightsRepositoryProvider).summary(days),
);
final insightsTrendProvider = FutureProvider.autoDispose.family<List<InsightsDay>, int>(
  (ref, days) => ref.read(insightsRepositoryProvider).trend(days),
);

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
    final trend = ref.watch(insightsTrendProvider(_days)).value ?? const [];
    final summary = ref.watch(insightsSummaryProvider(_days));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.insights)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x4),
          children: [
            InsightsStage(
              days: _days,
              onDays: (days) => setState(() => _days = days),
              tile: _tile,
              onTile: (tile) => setState(() => _tile = tile),
              summary: summary.value,
              trend: trend,
            ),
            const SizedBox(height: Spacing.x6),
            switch (summary) {
              AsyncValue(:final value?) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Spacing.x6,
                  children: [
                    if (trend.isNotEmpty) TrendSections(trend: trend),
                    TopPostsSection(days: _days),
                    AudienceSection(days: _days),
                    VisitorsSection(summary: value),
                  ],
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
