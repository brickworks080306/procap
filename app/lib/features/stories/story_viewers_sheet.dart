import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/paged_list.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../levels/person_level.dart';
import 'stories_repository.dart';
import 'stories_row.dart';

/// Who viewed one of the reader's stories, latest first, a page at a time.
final storyViewersProvider =
    AsyncNotifierProvider.autoDispose.family<StoryViewersController, PagedList<StoryViewer>, String>(StoryViewersController.new);

class StoryViewersController extends PagedListController<StoryViewer> {
  StoryViewersController(this.storyId);

  final String storyId;

  @override
  int get pageSize => storyViewersPageSize;

  @override
  Future<List<StoryViewer>> fetchPage(StoryViewer? after) => ref.read(storiesRepositoryProvider).fetchViewers(storyId, after: after);
}

/// The "Viewed by" sheet over your own story, like Instagram's: each viewer's photo, name and how long ago.
class StoryViewersSheet extends ConsumerWidget {
  const StoryViewersSheet({super.key, required this.story});

  final Story story;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = storyViewersProvider(story.id);
    final viewers = ref.watch(provider);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (context, scrollController) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Semantics(header: true, child: Text(l10n.storyViewedBy(story.viewCount), style: Theme.of(context).textTheme.titleMedium)),
          ),
          Expanded(
            child: switch (viewers) {
              AsyncValue(:final value?) when value.items.isEmpty => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(l10n.storyNoViewsYet, style: Theme.of(context).textTheme.bodyLarge),
                ),
              AsyncValue(:final value?) => ListView.builder(
                  controller: scrollController,
                  itemCount: value.items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == value.items.length) {
                      return LoadMoreFooter(
                        hasMore: value.hasMore,
                        error: value.loadMoreError,
                        onLoadMore: () => ref.read(provider.notifier).loadMore(),
                      );
                    }
                    final viewer = value.items[index];
                    return ListTile(
                      leading: LevelPhoto(personId: viewer.id, name: viewer.name, photoPath: viewer.photoPath, size: 40),
                      title: Text(viewer.name),
                      trailing: Text(storyAge(viewer.viewedAt, DateTime.now(), l10n)),
                    );
                  },
                ),
              AsyncValue(:final error?) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(friendlyErrorMessage(error, l10n)),
                      TextButton(onPressed: () => ref.invalidate(provider), child: Text(l10n.tryAgain)),
                    ],
                  ),
                ),
              _ => const SkeletonList(rows: 4),
            },
          ),
        ],
      ),
    );
  }
}
