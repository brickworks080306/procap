import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/photo_compress.dart';
import '../nearby/nearby_repository.dart' show ListingKind;
import '../nearby/place_picker_screen.dart' show PostPlace;
import 'post.dart';
import '../../core/time_cursor.dart';
import '../../core/ignore_duplicate.dart';

/// How many posts the feed loads at a time (architecture: 10 items per load).
const feedPageSize = 10;

/// Most photos one post can have (same limit as the database).
const maxPhotosPerPost = 10;

/// Longer side of a full photo; the picker shrinks photos to this before anything else.
const fullPhotoSize = 1600.0;

/// Which posts a photo grid or list of thoughts shows: with photos or text only, from everyone or one author.
typedef PostGrid = ({String? authorId, bool photos});

/// The Feed's grid: everyone's posts with photos.
const everyonesPhotos = (authorId: null, photos: true);

final feedRepositoryProvider = Provider<FeedRepository>((ref) => FeedRepository(Supabase.instance.client));

/// Reads the feed and writes posts. Who can see and write what is decided by the database (row-level security).
class FeedRepository {
  FeedRepository(this._client);

  final SupabaseClient _client;
  final _random = Random.secure();

  /// The next [feedPageSize] posts after [after] (or the first page, without it): the ranked Home feed, or with a
  /// [tag], that hashtag's posts newest first.
  Future<List<Post>> fetchPage({Post? after, String? tag}) async {
    if (tag == null) return _markFollowed(await _rankedPage(after));
    // Read from the tag's index (newest first) rather than scanning every post for the tag.
    final query = _client.from('post_hashtags').select('post:posts!inner(${Post.columns})').eq('tag', tag);
    final rows = await query.pageByTime(
      afterTime: after?.createdAt,
      afterId: after?.id,
      limit: feedPageSize,
      timeColumn: 'post_created_at',
      idColumn: 'post_id',
    );
    return [for (final row in rows) _post(row['post'] as Map<String, dynamic>)];
  }

  /// A post read with [Post.columns], with links to its photos and its company's logo.
  Post _post(Map<String, dynamic> row) => Post.fromRow(
        row,
        photoUrl: _client.storage.from('post-photos').getPublicUrl,
        logoUrl: _client.storage.from('company-logos').getPublicUrl,
      );

  /// [posts] with the "Following" chip on those whose author the reader follows: one query for the page's authors.
  Future<List<Post>> _markFollowed(List<Post> posts) async {
    final myId = _client.auth.currentUser?.id;
    if (posts.isEmpty || myId == null) return posts;
    final rows = await _client
        .from('follows')
        .select('followee_id')
        .eq('follower_id', myId)
        .inFilter('followee_id', {for (final post in posts) post.authorId}.toList());
    final followed = {for (final row in rows) row['followee_id'] as String};
    return [for (final post in posts) followed.contains(post.authorId) ? post.withFollowedByMe() : post];
  }

  /// The Home feed as ranked by the server (ranked_feed(): network, city, freshness, popularity; plain newest first
  /// for people who turned personalisation off), then those posts' details.
  Future<List<Post>> _rankedPage(Post? after) async {
    final cursor = after?.feedCursor;
    final ranked = await _client.rpc<List<dynamic>>('ranked_feed', params: {
      if (cursor != null) 'as_of': cursor.scoredAsOf.toUtc().toIso8601String(),
      if (cursor != null) 'after_score': cursor.score,
      if (cursor != null) 'after_id': after?.id,
    });
    if (ranked.isEmpty) return const [];
    final cursors = <String, FeedCursor>{
      for (final row in ranked.cast<Map<String, dynamic>>())
        row['post_id'] as String: (score: (row['score'] as num).toDouble(), scoredAsOf: DateTime.parse(row['scored_as_of'] as String)),
    };
    final rows = await _client.from('posts').select(Post.columns).inFilter('id', cursors.keys.toList());
    final posts = {for (final row in rows) row['id'] as String: _post(row)};
    return [
      for (final MapEntry(key: id, value: cursor) in cursors.entries)
        if (posts[id] case final post?) post.inRankedFeed(cursor),
    ];
  }

  /// The next [feedPageSize] posts of [grid] after [after], newest first: posts with photos (the Feed's grid, a
  /// profile's Posts tab) or text only (a profile's Thoughts tab), from everyone or one author. Its own query, so a
  /// feed of mostly text never makes the grid page through everything looking for photos.
  Future<List<Post>> fetchGridPage(PostGrid grid, {Post? after}) async {
    var query = _client.from('posts').select(Post.columns);
    query = grid.photos ? query.neq('photos', '[]') : query.eq('photos', '[]');
    // A person's profile shows their own posts, not the ones they wrote for their company.
    if (grid.authorId case final authorId?) query = query.eq('author_id', authorId).isFilter('company_id', null);
    final rows = await query.pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: feedPageSize);
    return [for (final row in rows) _post(row)];
  }

  /// The boosted post for the next Home feed page, if the server has one for the reader (sponsored_post(): approved,
  /// running, within budget, aimed at them, not shown to them today). The server counts it as a view.
  Future<Post?> fetchSponsoredPost() async {
    final picked = await _client.rpc<List<dynamic>>('sponsored_post');
    if (picked.isEmpty) return null;
    final row = picked.first as Map<String, dynamic>;
    final post = await fetchPost(row['post_id'] as String);
    return post?.asSponsored(row['boost_id'] as String);
  }

  /// The reader tapped the boosted post's company; the company's results count it once.
  Future<void> recordBoostClick(String boostId) => _client.rpc<void>('record_boost_click', params: {'boost': boostId});

  /// "I'm interested" in a boosted post, or taken back (Undo): the company sees the reader's name and city.
  Future<void> setBoostInterest(String boostId, {required bool interested}) =>
      _client.rpc<void>('set_boost_interest', params: {'boost': boostId, 'interested': interested});

  /// One post, for a post shared in a chat; null when the reader cannot see it (removed, or its author's account gone).
  Future<Post?> fetchPost(String postId) async {
    final row = await _client.from('posts').select(Post.columns).eq('id', postId).maybeSingle();
    return row == null ? null : _post(row);
  }

  /// The reader's saved posts, most recently saved first. People can read only their own saves.
  Future<List<Post>> fetchSavedPage({Post? after}) async {
    final rows = await _client
        .from('saved_posts')
        .select('created_at, post:posts!inner(${Post.columns})')
        .pageByTime(afterTime: after?.savedAt, afterId: after?.id, limit: feedPageSize, idColumn: 'post_id');
    return [
      for (final row in rows)
        _post(row['post'] as Map<String, dynamic>).inSavedList(DateTime.parse(row['created_at'] as String)),
    ];
  }

  /// The reader's archived posts, newest first (my_archived_posts(): only their own, seen by nobody else).
  Future<List<Post>> fetchArchivedPage({Post? after}) async {
    final rows = await _client
        .rpc<PostgrestList>('my_archived_posts')
        .pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: feedPageSize)
        .select(Post.columns);
    return [for (final row in rows) _post(row)];
  }

  /// Archives the reader's own post: off their profile and every feed, kept in their archive. The server allows it
  /// only for their own post that is not held or removed by moderators.
  Future<void> archivePost(String postId) => _ownPostChange('archive_my_post', postId);

  /// Deletes the reader's own post (also from their archive). Kept on the server, seen by nobody.
  Future<void> deletePost(String postId) => _ownPostChange('delete_my_post', postId);

  /// Puts an archived post back on the reader's profile.
  Future<void> restorePost(String postId) => _ownPostChange('restore_my_post', postId);

  Future<void> _ownPostChange(String function, String postId) async {
    final changed = await _client.rpc<bool>(function, params: {'post': postId});
    // Not theirs, or moderators hold it: shown as the everyday "try again" message.
    if (!changed) throw StateError('$function refused $postId');
  }

  /// Saves the post for later. Saving it twice (a retry) is not an error.
  Future<void> save(String postId) async {
    await ignoreDuplicate(_client.from('saved_posts').insert({'post_id': postId}));
  }

  /// Takes the post off the reader's Saved screen. Row-level security limits the delete to their own save.
  Future<void> unsave(String postId) => _client.from('saved_posts').delete().eq('post_id', postId);

  /// Likes the post. Liking it twice (for example, a retry after a dropped connection) is not an error.
  Future<void> like(String postId) async {
    await ignoreDuplicate(_client.from('post_likes').insert({'post_id': postId}));
  }

  /// Takes back the reader's like. Row-level security limits the delete to their own like.
  Future<void> unlike(String postId) => _client.from('post_likes').delete().eq('post_id', postId);

  /// Changes the text of the reader's own post (null: a photo post without text) and returns it as saved, with the
  /// hashtags the server found in the new text. Null if it can no longer be edited (removed by moderators, or gone).
  Future<Post?> editPost(String postId, String? body) async {
    final updated = await _client.from('posts').update({'body': body}).eq('id', postId).select('id');
    if (updated.isEmpty) return null;
    return fetchPost(postId);
  }

  /// Uploads [photos] (already shrunk by the picker) into the person's folder, then saves the post.
  Future<void> createPost({required String userId, String? body, List<Uint8List> photos = const [], PostPlace? place, ListingKind? kind}) async {
    final savedPhotos = await Future.wait([for (final photo in photos) _uploadPhoto(userId, photo)]);
    await _client.from('posts').insert({
      'body': body,
      'photos': savedPhotos,
      if (place != null) ...{'lat': place.lat, 'lng': place.lng, 'locality': place.name, 'listing_kind': kind?.name},
    });
  }

  /// Saves a full JPEG and a small preview of [photo] and returns the post's entry for it.
  Future<Map<String, Object>> _uploadPhoto(String userId, Uint8List photo) async {
    // Re-encoding also removes the photo's hidden details (EXIF), such as where it was taken: the bucket is public.
    // The size limits act on the shorter side; the full photo is already small enough, so only the preview shrinks.
    final full = await compressPhoto(photo, maxSide: fullPhotoSize.toInt(), quality: 80);
    final preview = await compressPhoto(photo, maxSide: 540, quality: 70);
    final id = _newPhotoId();
    // A photo never changes once uploaded, so phones and the CDN may keep it for a year.
    const options = FileOptions(contentType: 'image/jpeg', cacheControl: '31536000');
    final bucket = _client.storage.from('post-photos');
    await Future.wait([
      bucket.uploadBinary('$userId/$id', full.bytes, fileOptions: options),
      bucket.uploadBinary('$userId/$id-preview', preview.bytes, fileOptions: options),
    ]);
    return {'id': id, 'width': preview.width, 'height': preview.height};
  }

  /// 32 random hex characters, the form the database expects for a photo id.
  String _newPhotoId() => [for (var i = 0; i < 16; i++) _random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
}
