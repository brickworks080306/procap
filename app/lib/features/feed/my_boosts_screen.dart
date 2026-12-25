import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/friendly_error_message.dart';
import '../../core/paged_list.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/undo_snack_bar.dart';
import '../../l10n/app_localizations.dart';
import 'boosts_repository.dart';
import '../../core/widgets/empty_state.dart';

final myBoostsProvider = AsyncNotifierProvider.autoDispose<MyBoostsController, PagedList<MyBoost>>(MyBoostsController.new);

class MyBoostsController extends PagedListController<MyBoost> {
  @override
  int get pageSize => myBoostsPageSize;

  @override
  Future<List<MyBoost>> fetchPage(MyBoost? after) => ref.read(boostsRepositoryProvider).fetchMyBoostsPage(after: after);
}

/// The person's boosts of their own posts: whether each is waiting, running or done, and what it reached.
class MyBoostsScreen extends ConsumerWidget {
  const MyBoostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    Widget message(String words, {Widget? action}) => ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [Text(words, style: text.bodyLarge, textAlign: TextAlign.center), ?action],
        );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myBoosts)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myBoostsProvider.future).then((_) {}, onError: (_) {}),
        child: switch (ref.watch(myBoostsProvider)) {
          AsyncValue(:final value?) when value.items.isEmpty => ListView(
              children: [EmptyState(icon: Icons.campaign_outlined, text: l10n.myBoostsEmpty)],
            ),
          AsyncValue(:final value?) => ListView.builder(
              padding: const EdgeInsets.all(Spacing.x4),
              itemCount: value.items.length + 1,
              itemBuilder: (context, index) => index < value.items.length
                  ? _BoostCard(boost: value.items[index])
                  : LoadMoreFooter(
                      hasMore: value.hasMore,
                      error: value.loadMoreError,
                      onLoadMore: ref.read(myBoostsProvider.notifier).loadMore,
                    ),
            ),
          AsyncValue(:final error?) => message(
              friendlyErrorMessage(error, l10n),
              action: TextButton(onPressed: () => ref.invalidate(myBoostsProvider), child: Text(l10n.tryAgain)),
            ),
          _ => ListView(children: const [SkeletonList()]),
        },
      ),
    );
  }
}

class _BoostCard extends ConsumerWidget {
  const _BoostCard({required this.boost});

  final MyBoost boost;

  void _stop(BuildContext context, WidgetRef ref) {
    final controller = ref.read(myBoostsProvider.notifier);
    final repository = ref.read(boostsRepositoryProvider);
    sendAfterUndo(
      context,
      AppLocalizations.of(context).boostStopped,
      onHide: () => controller.updateWhere((b) => b.id == boost.id, (b) => b.stopped()),
      onRestore: () => controller.updateWhere((b) => b.id == boost.id, (_) => boost),
      send: () => repository.stopBoost(boost.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern('en_IN');
    final rupees = NumberFormat.simpleCurrency(locale: 'en_IN', name: 'INR', decimalDigits: 0);
    final status = switch (boost.status) {
      BoostStatus.pending => l10n.boostStatusPending,
      BoostStatus.approved => l10n.boostStatusRunning,
      BoostStatus.rejected => l10n.boostStatusRejected,
      BoostStatus.stopped => l10n.boostStatusStopped,
      BoostStatus.finished => l10n.boostStatusFinished,
    };
    Widget figure(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(value, style: text.titleMedium), Text(label, style: text.bodySmall)],
          ),
        );
    return Card(
      margin: const EdgeInsets.only(bottom: Spacing.x3),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(boost.postBody, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodyLarge),
            const SizedBox(height: Spacing.x2),
            Chip(label: Text(status), visualDensity: VisualDensity.compact),
            if (boost.status == BoostStatus.rejected && boost.reviewNote != null)
              Text(boost.reviewNote!, style: text.bodyMedium),
            const SizedBox(height: Spacing.x3),
            Row(
              children: [
                figure(l10n.boostViews, number.format(boost.views)),
                figure(l10n.boostReach, number.format(boost.reach)),
                figure(l10n.boostClicks, number.format(boost.clicks)),
              ],
            ),
            const SizedBox(height: Spacing.x2),
            Text(l10n.boostSpentOf(rupees.format(boost.spentPaise / 100), rupees.format(boost.budgetPaise / 100)),
                style: text.bodyMedium),
            if (boost.canStop)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  style: inlineTextButtonStyle,
                  onPressed: () => _stop(context, ref),
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: Text(l10n.boostStop),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
