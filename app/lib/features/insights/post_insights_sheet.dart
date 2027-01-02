import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'colour_bar.dart';
import 'insights_repository.dart';
import 'insights_stage.dart';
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
    final colors = Theme.of(context).colorScheme;
    Widget figure(IconData icon, String label, int value) => SizedBox(
          width: 104,
          child: Column(
            children: [
              ExcludeSemantics(child: Icon(icon, size: 20, color: colors.onSurfaceVariant)),
              Text(insightsNumber.format(value), style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w600)),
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
                      runSpacing: Spacing.x6,
                      children: [
                        figure(Icons.visibility_outlined, l10n.insightsViews, value.views),
                        figure(Icons.campaign_outlined, l10n.insightsReached, value.reached),
                        figure(Icons.favorite_outline, l10n.insightsLikes, value.likes),
                        figure(Icons.chat_bubble_outline, l10n.insightsComments, value.comments),
                        figure(Icons.send_outlined, l10n.insightsShares, value.shares),
                        figure(Icons.bookmark_outline, l10n.insightsSaves, value.saves),
                      ],
                    ),
                    if (value.boostViews > 0) ...[
                      const SizedBox(height: Spacing.x4),
                      Row(
                        children: [
                          const ExcludeSemantics(child: Icon(Icons.rocket_launch_outlined)),
                          const SizedBox(width: Spacing.x2),
                          Expanded(child: Text(l10n.insightsFromBoost(value.boostViews, value.boostReached), style: text.bodyMedium)),
                        ],
                      ),
                      const SizedBox(height: Spacing.x2),
                      ColourBar(fraction: value.views == 0 ? 0 : value.boostViews / value.views, color: colors.primary),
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
