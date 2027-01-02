import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/event_logger.dart';
import '../../core/paged_list.dart';
import 'feed_repository.dart';
import 'live_post_counts.dart';
import 'post.dart';

/// A photo grid's posts (or a profile's thoughts), newest first, shared with the full-screen viewer so both show the
/// same likes and saves.
final photoFeedProvider = AsyncNotifierProvider.autoDispose.family<PhotoFeedController, PagedList<Post>, PostGrid>(
  PhotoFeedController.new,
);

/// The reader's saved posts, most recently saved first (the Saved screen).
final savedPostsProvider = AsyncNotifierProvider.autoDispose<SavedPostsController, PagedList<Post>>(SavedPostsController.new);

final archivedPostsProvider = AsyncNotifierProvider.autoDispose<ArchivedPostsController, PagedList<Post>>(
  ArchivedPostsController.new,
);

/// One post shared in a chat: its card, and the page it opens with likes, comments and saves. Empty when the reader
/// cannot see it.
final sharedPostProvider = AsyncNotifierProvider.autoDispose.family<SharedPostController, PagedList<Post>, String>(
  SharedPostController.new,
);

class PhotoFeedController extends PostListController {
  PhotoFeedController(this.grid);

  final PostGrid grid;

  @override
  Future<List<Post>> fetchPage(Post? after) => ref.read(feedRepositoryProvider).fetchGridPage(grid, after: after);
}

class SharedPostController extends PostListController {
  SharedPostController(this.postId);

  final String postId;

  @override
  Future<List<Post>> fetchPage(Post? after) async {
    if (after != null) return const [];
    final post = await ref.read(feedRepositoryProvider).fetchPost(postId);
    return [?post];
  }
}

class SavedPostsController extends PostListController {
  @override
  Future<List<Post>> fetchPage(Post? after) => ref.read(feedRepositoryProvider).fetchSavedPage(after: after);
}

/// The reader's archived posts (Settings → Archive).
class ArchivedPostsController extends PostListController {
  @override
  Future<List<Post>> fetchPage(Post? after) => ref.read(feedRepositoryProvider).fetchArchivedPage(after: after);
}

/// A paged list of posts the reader can like and save. Each change shows at once and is put back if saving fails
/// (the error is rethrown for the screen to show).
abstract class PostListController extends PagedListController<Post> {
  final Set<String> _inFlight = {};

  @override
  int get pageSize => feedPageSize;

  Future<void> toggleLike(Post post) async {
    if (!_inFlight.add('like ${post.id}')) return;
    final liked = !post.likedByMe;
    updateWhere((item) => item.id == post.id, (item) => item.withLike(liked));
    try {
      final repository = ref.read(feedRepositoryProvider);
      await (liked ? repository.like(post.id) : repository.unlike(post.id));
      if (liked && ref.mounted) ref.read(eventLoggerProvider).log('like', subjectType: 'post', subjectId: post.id);
    } catch (_) {
      updateWhere((item) => item.id == post.id, (item) => item.withLike(!liked));
      rethrow;
    } finally {
      _inFlight.remove('like ${post.id}');
    }
  }

  /// Called when the server sends the post's new counts, so they change while the reader looks at it.
  void countsChanged(String postId, PostCounts counts) =>
      updateWhere((item) => item.id == postId, (item) => item.withCounts(likes: counts.likes, comments: counts.comments));

  /// Called after the author edited the post, so this list shows the new text without reloading.
  void postEdited(Post saved) => updateWhere((item) => item.id == saved.id, (item) => item.withTextOf(saved));

  Future<void> toggleSave(Post post) async {
    if (!_inFlight.add('save ${post.id}')) return;
    final saved = !post.savedByMe;
    updateWhere((item) => item.id == post.id, (item) => item.withSave(saved));
    try {
      final repository = ref.read(feedRepositoryProvider);
      await (saved ? repository.save(post.id) : repository.unsave(post.id));
    } catch (_) {
      updateWhere((item) => item.id == post.id, (item) => item.withSave(!saved));
      rethrow;
    } finally {
      _inFlight.remove('save ${post.id}');
    }
  }
}
