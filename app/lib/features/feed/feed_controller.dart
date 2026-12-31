import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/event_logger.dart';
import '../auth/auth_service.dart';
import 'feed_repository.dart';
import 'live_post_counts.dart';
import 'post.dart';

/// The posts loaded so far, and whether more can be loaded.
class FeedState {
  const FeedState({required this.posts, required this.hasMore, this.loadMoreError});

  final List<Post> posts;
  final bool hasMore;

  /// Why the last attempt to load more failed; cleared when the next attempt starts.
  final Object? loadMoreError;
}

/// Where a Home feed page's boosted post goes: after this many of its posts, so at most one post in 10 is sponsored.
const sponsoredSlot = 5;

/// A list of posts: the Home feed (tag null), or one hashtag's posts.
final feedProvider = AsyncNotifierProvider.autoDispose.family<FeedController, FeedState, String?>(FeedController.new);

/// A feed: newest posts first, [feedPageSize] at a time. Refreshing reloads from the top.
class FeedController extends AsyncNotifier<FeedState> {
  FeedController(this.tag);

  /// Only posts with this hashtag; null for the Home feed.
  final String? tag;

  bool _loadingMore = false;
  final Set<String> _likesInFlight = {};
  final Set<String> _savesInFlight = {};
  final Set<String> _interestInFlight = {};

  /// Goes up on every (re)load, so a page or like that finishes after a refresh knows it is out of date.
  int _generation = 0;

  @override
  Future<FeedState> build() async {
    _generation++;
    ref.watch(authChangesProvider);
    final repository = ref.watch(feedRepositoryProvider);
    // Asked for alongside the page; it never fails, so the page's own error is the one shown.
    final sponsored = _sponsored(repository);
    final posts = await repository.fetchPage(tag: tag);
    return FeedState(posts: _withSponsored(posts, await sponsored, const {}), hasMore: posts.length == feedPageSize);
  }

  /// The Home feed page's boosted post, asked for alongside the page so it adds no wait. An ad that fails to load
  /// is left out rather than failing the feed.
  Future<Post?> _sponsored(FeedRepository repository) async {
    if (tag != null) return null;
    try {
      return await repository.fetchSponsoredPost();
    } catch (_) {
      return null;
    }
  }

  /// [page] with [sponsored] after its [sponsoredSlot]th post (or at its end, on a last short page), unless the
  /// post is already in [shown] or the page: a post appears once.
  static List<Post> _withSponsored(List<Post> page, Post? sponsored, Set<String> shown) {
    if (sponsored == null || page.isEmpty || shown.contains(sponsored.id) || page.any((post) => post.id == sponsored.id)) {
      return page;
    }
    return [...page]..insert(page.length < sponsoredSlot ? page.length : sponsoredSlot, sponsored);
  }

  /// Appends the next page. Does nothing while a page is already loading or when there is no more.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore || state.isLoading) return;
    final generation = _generation;
    _loadingMore = true;
    if (current.loadMoreError != null) state = AsyncData(FeedState(posts: current.posts, hasMore: true));
    try {
      final repository = ref.read(feedRepositoryProvider);
      // The cursor is the last ranked post: a sponsored post carries none.
      final after = current.posts.lastWhere((post) => post.boostId == null, orElse: () => current.posts.last);
      final sponsoredPost = _sponsored(repository);
      final next = await repository.fetchPage(after: after, tag: tag);
      final sponsored = await sponsoredPost;
      final latest = _stillContinues(current, generation);
      if (latest == null) return;
      // Ranked scores move with likes and comments between pages, so a post can come again: show it once.
      final shown = {for (final post in latest.posts) post.id};
      final fresh = next.where((post) => !shown.contains(post.id)).toList();
      state = AsyncData(FeedState(
        posts: [...latest.posts, ..._withSponsored(fresh, sponsored, shown)],
        hasMore: next.length == feedPageSize,
      ));
    } catch (error) {
      final latest = _stillContinues(current, generation);
      if (latest == null) return;
      state = AsyncData(FeedState(posts: latest.posts, hasMore: true, loadMoreError: error));
    } finally {
      _loadingMore = false;
    }
  }

  /// The latest posts, if a page fetched after [pagedFrom] still belongs at their end: the screen is still open and
  /// no refresh replaced the list meanwhile (a like during a refresh can end its loading state early).
  FeedState? _stillContinues(FeedState pagedFrom, int generation) {
    if (!ref.mounted || generation != _generation) return null;
    final latest = state.value;
    if (latest == null || latest.posts.lastOrNull?.id != pagedFrom.posts.last.id) return null;
    return latest;
  }

  /// Likes or unlikes the post. The screen changes at once; if saving fails, it changes back and the error is
  /// rethrown for the screen to show. Taps while a change is being saved are ignored.
  Future<void> toggleLike(String postId) async {
    final post = state.value?.posts.where((post) => post.id == postId).firstOrNull;
    if (post == null || !_likesInFlight.add(postId)) return;
    final liked = !post.likedByMe;
    final generation = _generation;
    _updateEverywhere(postId, (post) => post.withLike(liked));
    try {
      final repository = ref.read(feedRepositoryProvider);
      await (liked ? repository.like(postId) : repository.unlike(postId));
      if (liked && ref.mounted) ref.read(eventLoggerProvider).log('like', subjectType: 'post', subjectId: postId);
    } catch (_) {
      if (ref.mounted && generation == _generation) _updateEverywhere(postId, (post) => post.withLike(!liked));
      rethrow;
    } finally {
      _likesInFlight.remove(postId);
    }
  }

  /// Saves or unsaves the post for the reader's Saved screen, the same way as [toggleLike].
  Future<void> toggleSave(String postId) async {
    final post = state.value?.posts.where((post) => post.id == postId).firstOrNull;
    if (post == null || !_savesInFlight.add(postId)) return;
    final saved = !post.savedByMe;
    final generation = _generation;
    _updateEverywhere(postId, (post) => post.withSave(saved));
    try {
      final repository = ref.read(feedRepositoryProvider);
      await (saved ? repository.save(postId) : repository.unsave(postId));
    } catch (_) {
      if (ref.mounted && generation == _generation) _updateEverywhere(postId, (post) => post.withSave(!saved));
      rethrow;
    } finally {
      _savesInFlight.remove(postId);
    }
  }

  /// "I'm interested" in the boosted post, or taken back (Undo), the same way as [toggleLike].
  Future<void> setInterest(String postId, {required bool interested}) async {
    final post = state.value?.posts.where((post) => post.id == postId).firstOrNull;
    final boostId = post?.boostId;
    if (post == null || boostId == null || post.interested == interested || !_interestInFlight.add(postId)) return;
    final generation = _generation;
    _updatePost(postId, (post) => post.withInterest(interested));
    try {
      await ref.read(feedRepositoryProvider).setBoostInterest(boostId, interested: interested);
    } catch (_) {
      if (ref.mounted && generation == _generation) _updatePost(postId, (post) => post.withInterest(!interested));
      rethrow;
    } finally {
      _interestInFlight.remove(postId);
    }
  }

  /// Called after the author edited the post, so the feed shows the new text without reloading.
  void postEdited(Post saved) => _updateEverywhere(saved.id, (post) => post.withTextOf(saved));

  /// Called when the server sends the post's new counts, so they change while the reader looks at it.
  void countsChanged(String postId, PostCounts counts) =>
      _updateEverywhere(postId, (post) => post.withCounts(likes: counts.likes, comments: counts.comments));

  /// Called after the reader commented on the post, so its count is right without reloading the feed.
  void commentAdded(String postId) => _updateEverywhere(postId, (post) => post.withCommentAdded());

  /// Takes the post off this feed at once ("Not interested") and returns what puts it back where it was (Undo).
  void Function() hidePost(String postId) {
    final current = state.value;
    final index = current?.posts.indexWhere((post) => post.id == postId) ?? -1;
    if (current == null || index < 0) return () {};
    final hidden = current.posts[index];
    _setPosts(current, [...current.posts]..removeAt(index));
    return () {
      final latest = state.value;
      if (!ref.mounted || latest == null || latest.posts.any((post) => post.id == postId)) return;
      _setPosts(latest, [...latest.posts]..insert(index.clamp(0, latest.posts.length), hidden));
    };
  }

  void _setPosts(FeedState from, List<Post> posts) =>
      state = AsyncData(FeedState(posts: posts, hasMore: from.hasMore, loadMoreError: from.loadMoreError));

  /// Updates the post in this list and, for a tag page, in the Home feed under it, so both show the same counts.
  void _updateEverywhere(String postId, Post Function(Post post) update) {
    _updatePost(postId, update);
    // exists: only a Home feed that is already loaded; reading it otherwise would fetch it.
    if (tag != null && ref.read(feedProvider(null).exists)) ref.read(feedProvider(null).notifier)._updatePost(postId, update);
  }

  void _updatePost(String postId, Post Function(Post post) update) {
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null) return;
    _setPosts(current, [for (final post in current.posts) post.id == postId ? update(post) : post]);
  }
}
