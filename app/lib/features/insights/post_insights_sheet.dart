import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'insights_charts.dart';
import 'insights_repository.dart';
import '../../core/widgets/app_sheet.dart';

final postInsightsProvider = FutureProvider.autoDispose.family<PostInsights, String>(
  (ref, postId) => ref.read(insightsRepositoryProvider).postInsights(postId),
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
    final text = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern('en_IN');
    Widget figure(IconData icon, Color color, String label, int value) => Container(
          width: 104,
          padding: const EdgeInsets.all(Spacing.x3),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(Radii.container)),
          child: Column(
            children: [
              CircleAvatar(radius: 16, backgroundColor: color, child: Icon(icon, size: 18, color: procapNavy)),
              const SizedBox(height: Spacing.x1),
              Text(number.format(value), style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              Text(label, style: text.bodySmall, textAlign: TextAlign.center),
            ],
          ),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.postInsights, style: text.titleLarge),
            const SizedBox(height: Spacing.x4),
            switch (ref.watch(postInsightsProvider(postId))) {
              AsyncValue(:final value?) => Column(
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: Spacing.x2,
                      runSpacing: Spacing.x2,
                      children: [
                        figure(Icons.visibility_outlined, procapViolet, l10n.insightsViews, value.views),
                        figure(Icons.campaign_outlined, procapMint, l10n.insightsReached, value.reached),
                        figure(Icons.favorite_outline, procapPink, l10n.insightsLikes, value.likes),
                        figure(Icons.chat_bubble_outline, procapAmber, l10n.insightsComments, value.comments),
                        figure(Icons.send_outlined, procapCoral, l10n.insightsShares, value.shares),
                        figure(Icons.bookmark_outline, procapIce, l10n.insightsSaves, value.saves),
                      ],
                    ),
                    if (value.boostViews > 0) ...[
                      const SizedBox(height: Spacing.x4),
                      Row(
                        children: [
                          const ExcludeSemantics(child: Icon(Icons.rocket_launch_outlined, color: procapAmber)),
                          const SizedBox(width: Spacing.x2),
                          Expanded(child: Text(l10n.insightsFromBoost(value.boostViews, value.boostReached), style: text.bodyMedium)),
                        ],
                      ),
                      const SizedBox(height: Spacing.x2),
                      ColourBar(fraction: value.views == 0 ? 0 : value.boostViews / value.views, color: procapAmber, height: 12),
                    ],
                  ],
                ),
              AsyncValue(:final error?) => Text(friendlyErrorMessage(error, l10n)),
              _ => const SkeletonList(rows: 2),
            },
          ],
        ),
      ),
    );
  }
}
