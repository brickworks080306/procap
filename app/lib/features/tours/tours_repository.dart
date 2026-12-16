import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/ignore_duplicate.dart';
import '../../core/paged_list.dart';
import '../../core/upload_once.dart';
import '../../core/video_picker.dart';
import '../feed/post.dart';

/// How many tours the Tours tab loads at a time: a few videos ahead, without fetching links nobody swipes to.
const toursPageSize = 5;

/// A short vertical video of a property, and who posted it.
class Tour {
  const Tour({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorPhotoPath,
    this.caption,
    this.locality,
    required this.videoUrl,
    this.posterUrl,
    required this.createdAt,
    this.rankCursor,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String? authorPhotoPath;
  final String? caption;
  final String? locality;
  final String videoUrl;

  /// The video's first frame, shown while the video loads; null for a tour without one.
  final String? posterUrl;
  final DateTime createdAt;

  /// Where this tour sits in the ranked list, for asking for the page after it.
  final FeedCursor? rankCursor;
}

final toursRepositoryProvider = Provider<ToursRepository>((ref) => ToursRepository(Supabase.instance.client));

/// Posts and reads property tours. Who can see which tour, and in what order, is decided by the database.
class ToursRepository {
  ToursRepository(this._client);

  final SupabaseClient _client;

  /// The next [toursPageSize] tours after [after] (or the first page), best first: ranked by public.ranked_tours,
  /// then read in that order.
  Future<List<Tour>> fetchPage({Tour? after}) async {
    final cursor = after?.rankCursor;
    final ranked = await _client.rpc<List<dynamic>>(
      'ranked_tours',
      params: {
        if (cursor != null) 'as_of': cursor.scoredAsOf.toUtc().toIso8601String(),
        if (cursor != null) 'after_score': cursor.score,
        if (cursor != null) 'after_id': after?.id,
      },
    );
    if (ranked.isEmpty) return const [];
    final cursors = <String, FeedCursor>{
      for (final row in ranked.cast<Map<String, dynamic>>())
        row['tour_id'] as String: (
          score: (row['score'] as num).toDouble(),
          scoredAsOf: DateTime.parse(row['scored_as_of'] as String),
        ),
    };
    final publicUrl = _client.storage.from('tours').getPublicUrl;
    final rows = await _client
        .from('tours')
        .select(
          'id, caption, locality, video_path, poster_path, created_at, author:profiles!tours_author_id_fkey!inner(id, full_name, avatar_path)',
        )
        .inFilter('id', cursors.keys.toList());
    final tours = {
      for (final row in rows)
        if (row['author'] case final Map<String, dynamic> author)
          row['id'] as String: Tour(
            id: row['id'] as String,
            authorId: author['id'] as String,
            authorName: author['full_name'] as String,
            authorPhotoPath: author['avatar_path'] as String?,
            caption: row['caption'] as String?,
            locality: row['locality'] as String?,
            videoUrl: publicUrl(row['video_path'] as String),
            posterUrl: switch (row['poster_path']) {
              final String path => publicUrl(path),
              _ => null,
            },
            createdAt: DateTime.parse(row['created_at'] as String),
            rankCursor: cursors[row['id']],
          ),
    };
    return [for (final id in cursors.keys) ?tours[id]];
  }

  /// Uploads [video] (and its cover) into the person's folder, then saves the tour as [id]. Safe to call again with the
  /// same [id] after a failure: what already went up is kept.
  Future<void> post({
    required String id,
    required String userId,
    required PickedVideo video,
    String? caption,
    String? locality,
  }) async {
    final bucket = _client.storage.from('tours');
    final videoPath = '$userId/$id.mp4';
    await uploadOnce(bucket, videoPath, video.bytes, 'video/mp4');
    final poster = video.poster;
    final posterPath = poster == null ? null : '$userId/$id.jpg';
    if (poster != null && posterPath != null) await uploadOnce(bucket, posterPath, poster, 'image/jpeg');
    await ignoreDuplicate(
      _client.from('tours').insert({
        'id': id,
        'video_path': videoPath,
        'poster_path': posterPath,
        'caption': caption,
        'locality': locality,
        'duration_ms': tourDurationMs(video.length),
      }),
    );
  }
}

/// A tour's video length as the server stores it, for the ranking to tell watched from skipped: null when the phone
/// could not measure it (under a second), since the server takes 1 to 61 seconds.
int? tourDurationMs(Duration length) => length.inMilliseconds >= 1000 ? length.inMilliseconds : null;

/// The Tours tab's videos, best first, a page at a time.
final toursProvider = AsyncNotifierProvider.autoDispose<ToursController, PagedList<Tour>>(ToursController.new);

class ToursController extends PagedListController<Tour> {
  @override
  int get pageSize => toursPageSize;

  @override
  Future<List<Tour>> fetchPage(Tour? after) => ref.read(toursRepositoryProvider).fetchPage(after: after);

  // Ranking signals refresh hourly, so a tour can come again on a later page: show it once.
  @override
  bool isSameItem(Tour a, Tour b) => a.id == b.id;
}
