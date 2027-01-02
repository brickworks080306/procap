import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/ignore_duplicate.dart';
import '../../core/photo_compress.dart';
import '../../core/random_uuid.dart';
import '../../core/time_cursor.dart';
import '../../core/video_picker.dart';

/// One live story: its photo's or video's short-lived link, when it was posted, whether the reader has seen it and,
/// on the reader's own stories, how many people viewed it.
class Story {
  const Story({required this.id, required this.mediaUrl, this.isVideo = false, required this.createdAt, required this.seen, this.viewCount = 0});

  final String id;
  final String mediaUrl;
  final bool isVideo;
  final DateTime createdAt;
  final bool seen;
  final int viewCount;

  Story markedSeen() => Story(id: id, mediaUrl: mediaUrl, isVideo: isVideo, createdAt: createdAt, seen: true, viewCount: viewCount);
}

/// Someone who viewed one of the reader's stories, and when they first did.
class StoryViewer {
  const StoryViewer({required this.id, required this.name, this.photoPath, required this.viewedAt});

  final String id;
  final String name;
  final String? photoPath;
  final DateTime viewedAt;
}

/// How many viewers the Viewed by list loads at a time.
const storyViewersPageSize = 30;

/// One person's live stories in the Stories row, oldest first (the order they are watched in).
class StoryAuthor {
  const StoryAuthor({required this.authorId, required this.name, this.photoPath, required this.stories});

  final String authorId;
  final String name;
  final String? photoPath;
  final List<Story> stories;

  bool get allSeen => stories.every((story) => story.seen);
  DateTime get latest => stories.last.createdAt;
}

/// One story that is still live, as its author's only one, and when it stops being live.
typedef LiveStory = ({StoryAuthor author, DateTime expiresAt});

/// How long a story can be watched (the same as the database).
const storyLifetime = Duration(hours: 24);

final storiesRepositoryProvider = Provider<StoriesRepository>((ref) => StoriesRepository(Supabase.instance.client));

/// Posts and reads stories. Who can see which story, and for how long, is decided by the database.
class StoriesRepository {
  StoriesRepository(this._client);

  final SupabaseClient _client;

  /// The reader's own live stories and those of the people they follow, grouped by person: the reader first, then
  /// people with stories not yet seen, then the rest, newest first.
  Future<List<StoryAuthor>> fetchRow(String myId) async {
    final rows = (await _client.rpc<List<dynamic>>('stories_row')).cast<Map<String, dynamic>>();
    if (rows.isEmpty) return const [];
    // Ten minutes is plenty to watch the row; it is fetched again each time Explore opens.
    final links = await _client.storage.from('stories').createSignedUrlsResult([for (final row in rows) row['media_path'] as String], 600);
    final urlByPath = {for (final link in links.whereType<SignedUrlSuccess>()) link.path: link.signedUrl};
    final byAuthor = <String, StoryAuthor>{};
    for (final row in rows) {
      // A story whose photo or video never finished uploading has nothing to show.
      final mediaPath = row['media_path'] as String;
      final mediaUrl = urlByPath[mediaPath];
      if (mediaUrl == null) continue;
      final authorId = row['author_id'] as String;
      final story = Story(
        id: row['story_id'] as String,
        mediaUrl: mediaUrl,
        isVideo: mediaPath.endsWith('.mp4'),
        createdAt: DateTime.parse(row['created_at'] as String),
        seen: row['seen'] as bool,
        viewCount: row['view_count'] as int,
      );
      final author = byAuthor[authorId];
      byAuthor[authorId] = StoryAuthor(
        authorId: authorId,
        name: row['author_name'] as String,
        photoPath: row['author_photo_path'] as String?,
        stories: [...?author?.stories, story],
      );
    }
    return sortStoryAuthors(byAuthor.values, myId);
  }

  /// The story while it is live and the reader may see it, otherwise null.
  Future<LiveStory?> fetchLive(String storyId) async {
    final row = await _client
        .from('stories')
        .select('media_path, created_at, expires_at, author_id, author:profiles!stories_author_id_fkey(full_name, avatar_path), views:story_views(count)')
        .eq('id', storyId)
        // Authors can read their own expired stories too.
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .maybeSingle();
    if (row == null) return null;
    final mediaPath = row['media_path'] as String;
    final profile = row['author'] as Map<String, dynamic>;
    final views = (row['views'] as List<dynamic>).cast<Map<String, dynamic>>();
    final story = Story(
      id: storyId,
      mediaUrl: await _client.storage.from('stories').createSignedUrl(mediaPath, 3600),
      isVideo: mediaPath.endsWith('.mp4'),
      createdAt: DateTime.parse(row['created_at'] as String),
      seen: true,
      viewCount: views.single['count'] as int,
    );
    return (
      author: StoryAuthor(
        authorId: row['author_id'] as String,
        name: profile['full_name'] as String,
        photoPath: profile['avatar_path'] as String?,
        stories: [story],
      ),
      expiresAt: DateTime.parse(row['expires_at'] as String),
    );
  }

  /// Uploads [photo] into the person's folder (re-encoded, which also removes where it was taken), then saves the story.
  Future<void> post({required String userId, required Uint8List photo}) async {
    final id = randomUuid();
    final path = '$userId/$id.jpg';
    final compressed = await compressPhoto(photo, maxSide: 1280, quality: 75);
    await _client.storage.from('stories').uploadBinary(path, compressed.bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
    await _client.from('stories').insert({'id': id, 'media_path': path});
  }

  /// Uploads [video], already shrunk on the phone, into the person's folder, then saves the story.
  Future<void> postVideo({required String userId, required PickedVideo video}) async {
    final id = randomUuid();
    final path = '$userId/$id.mp4';
    await _client.storage.from('stories').uploadBinary(path, video.bytes, fileOptions: const FileOptions(contentType: 'video/mp4'));
    await _client.from('stories').insert({'id': id, 'media_path': path});
  }

  /// Who viewed one of the reader's own stories, latest first, [storyViewersPageSize] at a time after [after]. Only
  /// the author can read a story's views; the database hides them from everyone else.
  Future<List<StoryViewer>> fetchViewers(String storyId, {StoryViewer? after}) async {
    final rows = await _client
        .from('story_views')
        .select('viewer_id, viewed_at, viewer:profiles!story_views_viewer_id_fkey!inner(full_name, avatar_path)')
        .eq('story_id', storyId)
        .pageByTime(afterTime: after?.viewedAt, afterId: after?.id, limit: storyViewersPageSize, timeColumn: 'viewed_at', idColumn: 'viewer_id');
    return [
      for (final row in rows)
        StoryViewer(
          id: row['viewer_id'] as String,
          name: (row['viewer'] as Map<String, dynamic>)['full_name'] as String,
          photoPath: (row['viewer'] as Map<String, dynamic>)['avatar_path'] as String?,
          viewedAt: DateTime.parse(row['viewed_at'] as String),
        ),
    ];
  }

  /// Records that the reader watched the story. Watching it again changes nothing.
  Future<void> markSeen(String storyId) => ignoreDuplicate(_client.from('story_views').insert({'story_id': storyId}));
}

/// The row's order: the reader's own stories first, then people with stories not yet seen, then the rest; newest first
/// within each.
List<StoryAuthor> sortStoryAuthors(Iterable<StoryAuthor> authors, String myId) {
  int rank(StoryAuthor author) => author.authorId == myId ? 0 : (author.allSeen ? 2 : 1);
  return authors.toList()
    ..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : b.latest.compareTo(a.latest);
    });
}
