import 'dart:typed_data';

import 'package:procap/features/nearby/nearby_repository.dart';
import 'package:procap/features/nearby/place_picker_screen.dart';
import 'package:procap/features/feed/feed_repository.dart';
import 'package:procap/features/feed/post.dart';

import 'fake_profile_repository.dart';

/// Stands in for the posts table in widget tests. Pages the same way the database does: newest first, by cursor.
class FakeFeedRepository implements FeedRepository {
  FakeFeedRepository({List<Post> posts = const []}) : posts = [...posts];

  /// Every post, newest first.
  final List<Post> posts;

  /// While set, every fetchPage call fails with this error.
  Object? fetchError;

  /// When set, each next page repeats the post it continues after (as a ranked feed can when scores move).
  bool repeatLastPostOnNextPage = false;

  /// While set, every createPost call fails with this error.
  Object? createError;

  /// How many pages the app asked for.
  int fetchCalls = 0;

  /// The photos of every post created, in order.
  final List<List<Uint8List>> createdPhotos = [];

  /// The place of every post created (null for none), in order.
  final List<PostPlace?> createdPlaces = [];

  /// Listing, site visit or rental, of every post created (null for none), in order.
  final List<ListingKind?> createdKinds = [];

  /// While set, every like and unlike fails with this error.
  Object? likeError;

  /// Ids of the posts the test person likes, as the database would hold them.
  final Set<String> likedPostIds = {};

  @override
  Future<Post?> fetchPost(String postId) async => posts.where((post) => post.id == postId).firstOrNull;

  /// The boosted post the server hands out with each Home feed page (null: none).
  Post? sponsored;

  /// Boosts the test person said they are interested in.
  final Set<String> interestedBoostIds = {};

  @override
  Future<Post?> fetchSponsoredPost() async => sponsored;

  @override
  Future<void> recordBoostClick(String boostId) async {}

  @override
  Future<void> setBoostInterest(String boostId, {required bool interested}) async =>
      interested ? interestedBoostIds.add(boostId) : interestedBoostIds.remove(boostId);

  @override
  Future<void> like(String postId) async {
    final error = likeError;
    if (error != null) throw error;
    likedPostIds.add(postId);
  }

  @override
  Future<void> unlike(String postId) async {
    final error = likeError;
    if (error != null) throw error;
    likedPostIds.remove(postId);
  }

  @override
  Future<List<Post>> fetchPage({Post? after, String? tag}) async {
    fetchCalls++;
    final error = fetchError;
    if (error != null) throw error;
    final matching = switch (tag) {
      null => posts,
      final tag => posts.where((post) => post.tags.contains(tag)).toList(),
    };
    final start = after == null ? 0 : matching.indexWhere((post) => post.id == after.id) + 1;
    // Plays a ranked post moving across the cursor: the next page starts with the last post again.
    if (after != null && repeatLastPostOnNextPage) return [after, ...matching.skip(start).take(feedPageSize - 1)];
    return matching.skip(start).take(feedPageSize).toList();
  }

  /// Ids of the posts the test person saved, newest save first, as the database would hold them.
  final List<String> savedPostIds = [];

  @override
  Future<List<Post>> fetchGridPage(PostGrid grid, {Post? after}) async {
    final error = fetchError;
    if (error != null) throw error;
    final matching = posts
        .where((post) => post.photos.isNotEmpty == grid.photos && (grid.authorId == null || post.authorId == grid.authorId))
        .map(_withMarks)
        .toList();
    final start = after == null ? 0 : matching.indexWhere((post) => post.id == after.id) + 1;
    return matching.skip(start).take(feedPageSize).toList();
  }

  @override
  Future<List<Post>> fetchSavedPage({Post? after}) async {
    final error = fetchError;
    if (error != null) throw error;
    final saved = [
      for (final id in savedPostIds)
        if (posts.where((post) => post.id == id).firstOrNull case final post?) _withMarks(post).inSavedList(DateTime.now()),
    ];
    final start = after == null ? 0 : saved.indexWhere((post) => post.id == after.id) + 1;
    return saved.skip(start).take(feedPageSize).toList();
  }

  @override
  Future<void> save(String postId) async {
    final error = likeError;
    if (error != null) throw error;
    if (!savedPostIds.contains(postId)) savedPostIds.insert(0, postId);
  }

  @override
  Future<void> unsave(String postId) async {
    final error = likeError;
    if (error != null) throw error;
    savedPostIds.remove(postId);
  }

  /// The reader's archived posts, newest first, and the ids of posts they deleted, as the database would hold them.
  final List<Post> archivedPosts = [];
  final List<String> deletedPostIds = [];

  /// While set, every archive, delete and restore fails with this error.
  Object? ownPostError;

  @override
  Future<List<Post>> fetchArchivedPage({Post? after}) async {
    final error = fetchError;
    if (error != null) throw error;
    final start = after == null ? 0 : archivedPosts.indexWhere((post) => post.id == after.id) + 1;
    return archivedPosts.skip(start).take(feedPageSize).map(_withMarks).toList();
  }

  @override
  Future<void> archivePost(String postId) async {
    final error = ownPostError;
    if (error != null) throw error;
    final index = posts.indexWhere((post) => post.id == postId);
    if (index < 0) throw StateError('archive_my_post refused $postId');
    archivedPosts.insert(0, posts.removeAt(index));
  }

  @override
  Future<void> deletePost(String postId) async {
    final error = ownPostError;
    if (error != null) throw error;
    final before = posts.length + archivedPosts.length;
    posts.removeWhere((post) => post.id == postId);
    archivedPosts.removeWhere((post) => post.id == postId);
    if (posts.length + archivedPosts.length == before) throw StateError('delete_my_post refused $postId');
    deletedPostIds.add(postId);
  }

  @override
  Future<void> restorePost(String postId) async {
    final error = ownPostError;
    if (error != null) throw error;
    final index = archivedPosts.indexWhere((post) => post.id == postId);
    if (index < 0) throw StateError('restore_my_post refused $postId');
    posts
      ..add(archivedPosts.removeAt(index))
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// The post as the reader would get it: with their own like and save.
  Post _withMarks(Post post) =>
      post.withLike(post.likedByMe || likedPostIds.contains(post.id)).withSave(savedPostIds.contains(post.id));

  /// While set, every editPost call fails with this error.
  Object? editError;

  @override
  Future<Post?> editPost(String postId, String? body) async {
    final error = editError;
    if (error != null) throw error;
    final index = posts.indexWhere((post) => post.id == postId);
    if (index < 0) return null;
    final old = posts[index];
    final tags = {for (final match in RegExp(r'#(\w+)').allMatches(body ?? '')) match[1]!.toLowerCase()}.toList();
    posts[index] = old.withTextOf(
      Post(id: old.id, createdAt: old.createdAt, authorId: old.authorId, authorName: old.authorName, body: body, tags: tags, editedAt: DateTime.now()),
    );
    return _withMarks(posts[index]);
  }

  @override
  Future<void> createPost({required String userId, String? body, List<Uint8List> photos = const [], PostPlace? place, ListingKind? kind}) async {
    final error = createError;
    if (error != null) throw error;
    createdPhotos.add(photos);
    createdPlaces.add(place);
    createdKinds.add(kind);
    posts.insert(
      0,
      samplePost(
        id: 'new-${posts.length}',
        body: body,
        withText: body != null,
        photoCount: photos.length,
        authorId: userId,
        authorName: FakeProfileRepository.defaultProfile.fullName,
      ),
    );
  }
}

/// A post by Ravi, made [minutesAgo] minutes ago, with [photoCount] photos.
/// Its text is [body], or "Post [id]" without it; [withText] false makes a photo-only post.
Post samplePost({
  required String id,
  String? body,
  bool withText = true,
  int photoCount = 0,
  int minutesAgo = 5,
  String authorId = 'b0000000-0000-0000-0000-000000000002',
  String authorName = 'Ravi Meena',
  int likeCount = 0,
  int commentCount = 0,
  bool likedByMe = false,
  List<String> tags = const [],
  String? authorHeadline,
  bool followedByMe = false,
}) =>
    Post(
      id: id,
      body: withText ? body ?? 'Post $id' : null,
      photos: [
        for (var i = 0; i < photoCount; i++)
          PostPhoto(previewUrl: 'https://photos.test/$id-$i-preview', fullUrl: 'https://photos.test/$id-$i', width: 540, height: 720),
      ],
      createdAt: DateTime.now().subtract(Duration(minutes: minutesAgo)),
      authorId: authorId,
      authorName: authorName,
      likeCount: likeCount,
      commentCount: commentCount,
      likedByMe: likedByMe,
      authorHeadline: authorHeadline,
      followedByMe: followedByMe,
      tags: tags,
    );
