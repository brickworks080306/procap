import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../l10n/app_localizations.dart';
import '../feed/photo_feed_controller.dart';
import '../feed/post_card.dart';
import '../../core/widgets/empty_state.dart';

/// Posts the reader saved for later, most recently saved first. Only they can see this list.
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.saved)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(savedPostsProvider.future).then((_) {}, onError: (_) {}),
        child: switch (ref.watch(savedPostsProvider)) {
          AsyncValue(:final value?) when value.items.isEmpty => ListView(
              children: [EmptyState(icon: Icons.bookmark_border_rounded, text: l10n.savedEmpty)],
            ),
          AsyncValue(:final value?) => ListView.builder(
              itemCount: value.items.length + 1,
              itemBuilder: (context, index) => index < value.items.length
                  ? PostCard(post: value.items[index], feedTag: null, list: (ref) => ref.read(savedPostsProvider.notifier))
                  : LoadMoreFooter(
                      hasMore: value.hasMore,
                      error: value.loadMoreError,
                      onLoadMore: ref.read(savedPostsProvider.notifier).loadMore,
                    ),
            ),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                TextButton(onPressed: () => ref.invalidate(savedPostsProvider), child: Text(l10n.tryAgain)),
              ],
            ),
          _ => ListView(children: const [PostCardSkeleton(), PostCardSkeleton()]),
        },
      ),
    );
  }
}
