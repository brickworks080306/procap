import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'colour_bar.dart';
import 'insights_repository.dart';
import 'insights_stage.dart';
import 'light_trail_chart.dart';
import 'night_panel.dart';
import 'share_ring.dart';
import '../../core/widgets/app_sheet.dart';

final postInsightsProvider = FutureProvider.autoDispose.family<PostInsights, String>(
  (ref, postId) => ref.read(insightsRepositoryProvider).postInsights(postId),
);

final postTrendProvider = FutureProvider.autoDispose.family<List<PostDay>, String>(
  (ref, postId) => ref.read(insightsRepositoryProvider).postTrend(postId),
);

/// The numbers for one of the person's own posts, in a sheet over the post.
Future<void> showPostInsights(BuildContext context, String postId) => showAppSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => _PostInsightsSheet(postId: postId),
    );

class _PostInsightsSheet extends ConsumerWidget {
  const _PostInsightsSheet({required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Spacing.x4,
          children: [
            Text(l10n.postInsights, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            ...switch (ref.watch(postInsightsProvider(postId))) {
              AsyncValue(:final value?) => _charts(context, value, ref.watch(postTrendProvider(postId)).value ?? const []),
              AsyncValue(:final error?) => [Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center)],
              _ => const [SkeletonList(rows: 4)],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _charts(BuildContext context, PostInsights post, List<PostDay> trend) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final reactions = post.likes + post.comments + post.shares + post.saves;
    final days = [for (final day in trend) day.day];
    // A line needs two days to go anywhere.
    bool hasLine(int Function(PostDay day) of) => trend.length > 1 && trend.any((day) => of(day) > 0);
    return [
      NightPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.insightsViews, style: text.titleSmall?.copyWith(color: procapCardHeadline)),
            Text(
              insightsNumber.format(post.views),
              style: text.displayLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600, height: 1.15),
            ),
            Text(l10n.insightsSeenBy(post.reached), style: text.bodyMedium?.copyWith(color: procapCardHeadline)),
            if (hasLine((day) => day.views)) ...[
              const SizedBox(height: Spacing.x3),
              LightTrailChart(
                days: days,
                values: [for (final day in trend) day.views],
                color: chartBlue,
                label: l10n.insightsViewsPerDay,
              ),
            ],
          ],
        ),
      ),
      NightPanel(
        title: l10n.insightsReactions,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Spacing.x4,
          children: [
            ShareRing(
              parts: reactionParts(l10n, likes: post.likes, comments: post.comments, shares: post.shares, saves: post.saves),
            ),
            if (post.reached > 0 && reactions > 0)
              Text(
                l10n.insightsPerHundred((reactions * 100 / post.reached).round()),
                style: text.labelLarge?.copyWith(color: procapWindowLight),
              ),
          ],
        ),
      ),
      if (hasLine((day) => day.reactions))
        NightPanel(
          title: l10n.insightsReactionsPerDay,
          child: LightTrailChart(
            days: days,
            values: [for (final day in trend) day.reactions],
            color: chartPink,
            label: l10n.insightsReactionsPerDay,
          ),
        ),
      if (post.boostViews > 0)
        NightPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Spacing.x3,
            children: [
              Row(
                spacing: Spacing.x2,
                children: [
                  const ExcludeSemantics(child: Icon(Icons.rocket_launch, color: chartAmber)),
                  Expanded(child: Text(l10n.insightsFromBoost(post.boostViews, post.boostReached), style: text.bodyMedium?.copyWith(color: Colors.white))),
                ],
              ),
              ColourBar(fraction: post.views == 0 ? 0 : post.boostViews / post.views, color: chartAmber),
            ],
          ),
        ),
    ];
  }
}
