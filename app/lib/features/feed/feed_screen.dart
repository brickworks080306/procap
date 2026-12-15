import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/view_tracker.dart';
import '../../l10n/app_localizations.dart';
import '../../core/procap_top_bar.dart';
import 'feed_controller.dart';
import 'feed_repository.dart';
import 'for_you_view.dart';
import 'post_card.dart';

/// The Feed tab: the top bar, then For you (the Stories row and everyone's posts). Map, Communities and Q&A are on
/// Explore.
class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(appBar: ProcapTopBar(), body: ForYouView());
}

/// Every post with one hashtag, newest first. Opened by tapping a tag.
class TagScreen extends StatelessWidget {
  const TagScreen({super.key, required this.tag});

  final String tag;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('#$tag')),
    body: FeedList(tag: tag),
  );
}

/// Posts newest first, [feedPageSize] at a time: pull down to refresh, more load while scrolling.
/// [header] widgets scroll above the posts.
class FeedList extends ConsumerWidget {
  const FeedList({super.key, required this.tag, this.header = const [], this.onRefresh});

  /// Only posts with this hashtag; null for the Home feed.
  final String? tag;
  final List<Widget> header;

  /// Called on pull-to-refresh, to refresh anything in [header] too.
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = feedProvider(tag);
    final feed = ref.watch(provider);
    // A failed refresh keeps the posts already on screen and says why.
    ref.listen(provider, (previous, next) {
      if (next case AsyncError(:final error, hasValue: true)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
      }
    });
    return RefreshIndicator(
      onRefresh: () {
        onRefresh?.call();
        // Errors reach the person through the listener above, so the refresh spinner just stops.
        return ref.refresh(provider.future).then((_) {}, onError: (_) {});
      },
      child: switch (feed) {
        AsyncValue(:final value?) => _posts(context, ref, value),
        // Also while Riverpod retries the failed load on its own, which counts as loading.
        AsyncValue(:final error?) => ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(friendlyErrorMessage(error, l10n), style: Theme.of(context).textTheme.bodyLarge),
            TextButton(onPressed: () => ref.invalidate(provider), child: Text(l10n.tryAgain)),
          ],
        ),
        _ => ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [...header, const PostCardSkeleton(), const PostCardSkeleton(), const PostCardSkeleton()],
        ),
      },
    );
  }

  Widget _posts(BuildContext context, WidgetRef ref, FeedState state) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final posts = state.posts;
    final notifier = ref.read(feedProvider(tag).notifier);
    // The header rows, then the posts, then one footer row.
    return ListView.builder(
      // Room to scroll the last post above the floating menu.
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: header.length + posts.length + 1,
      itemBuilder: (context, index) {
        if (index < header.length) return header[index];
        final postIndex = index - header.length;
        if (postIndex < posts.length) {
          final post = posts[postIndex];
          return ViewTracker(
            subjectType: 'post',
            subjectId: post.id,
            scope: tag,
            child: PostCard(post: post, feedTag: tag),
          );
        }
        if (posts.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(Spacing.x6),
            child: Text(
              tag == null ? l10n.feedEmpty : l10n.tagEmpty,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          );
        }
        final loadMoreError = state.loadMoreError;
        if (loadMoreError != null) {
          return Padding(
            padding: const EdgeInsets.all(Spacing.x4),
            child: Column(
              children: [
                Text(
                  friendlyErrorMessage(loadMoreError, l10n),
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                TextButton(onPressed: notifier.loadMore, child: Text(l10n.tryAgain)),
              ],
            ),
          );
        }
        if (!state.hasMore) return const SizedBox(height: Spacing.x8);
        // The footer is built only when it scrolls near the screen: that is the moment to load the next page.
        WidgetsBinding.instance.addPostFrameCallback((_) => notifier.loadMore());
        return const PostCardSkeleton();
      },
    );
  }
}
