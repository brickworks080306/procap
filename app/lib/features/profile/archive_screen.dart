import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../l10n/app_localizations.dart';
import '../feed/photo_feed_controller.dart';
import '../feed/post_card.dart';
import '../../core/widgets/empty_state.dart';

/// The reader's archived posts, newest first, like Instagram's archive: only they can see them, and each post's "⋯"
/// puts it back on their profile or deletes it.
class ArchiveScreen extends ConsumerWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.archive)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(archivedPostsProvider.future).then((_) {}, onError: (_) {}),
        child: switch (ref.watch(archivedPostsProvider)) {
          AsyncValue(:final value?) when value.items.isEmpty => ListView(
              children: [EmptyState(icon: Icons.archive_outlined, text: l10n.archiveEmpty)],
            ),
          AsyncValue(:final value?) => ListView.builder(
              itemCount: value.items.length + 1,
              itemBuilder: (context, index) => index < value.items.length
                  ? PostCard(post: value.items[index], feedTag: null, list: (ref) => ref.read(archivedPostsProvider.notifier), inArchive: true)
                  : LoadMoreFooter(
                      hasMore: value.hasMore,
                      error: value.loadMoreError,
                      onLoadMore: ref.read(archivedPostsProvider.notifier).loadMore,
                    ),
            ),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                TextButton(onPressed: () => ref.invalidate(archivedPostsProvider), child: Text(l10n.tryAgain)),
              ],
            ),
          _ => ListView(children: const [PostCardSkeleton(), PostCardSkeleton()]),
        },
      ),
    );
  }
}
