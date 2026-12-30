import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'comment.dart';
import '../../core/ignore_duplicate.dart';
import '../../core/time_cursor.dart';

/// How many comments (or replies) load at a time.
const commentsPageSize = 20;

final commentsRepositoryProvider = Provider<CommentsRepository>((ref) => CommentsRepository(Supabase.instance.client));

/// Reads and writes comments. Who can see and write what is decided by the database (row-level security).
class CommentsRepository {
  CommentsRepository(this._client);

  final SupabaseClient _client;

  /// The next [commentsPageSize] comments of [thread], oldest first, that come after [after].
  Future<List<Comment>> fetchPage(CommentThread thread, {Comment? after}) async {
    var query = _client.from('post_comments').select(Comment.columns).eq('post_id', thread.postId);
    final parentId = thread.parentId;
    query = parentId == null ? query.isFilter('parent_id', null) : query.eq('parent_id', parentId);
    final rows = await query.pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: commentsPageSize, oldestFirst: true);
    return rows.map(Comment.fromRow).toList();
  }

  /// Saves a comment (or, with a parent, a reply) and returns it as others will see it.
  Future<Comment> addComment(CommentThread thread, String body) async {
    final row = await _client
        .from('post_comments')
        .insert({'post_id': thread.postId, 'parent_id': thread.parentId, 'body': body})
        .select(Comment.columns)
        .single();
    return Comment.fromRow(row);
  }

  /// Likes the comment. Liking it twice (a retry after a dropped connection) is not an error.
  Future<void> likeComment(String commentId) async {
    await ignoreDuplicate(_client.from('comment_likes').insert({'comment_id': commentId}));
  }

  /// Takes back the reader's like. Row-level security limits the delete to their own like.
  Future<void> unlikeComment(String commentId) => _client.from('comment_likes').delete().eq('comment_id', commentId);
}
