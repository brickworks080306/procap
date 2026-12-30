import 'package:procap/features/feed/comment.dart';
import 'package:procap/features/feed/comments_repository.dart';

import 'fake_auth_service.dart';
import 'fake_profile_repository.dart';

/// Stands in for the post_comments table in widget tests. Pages the same way the database does: oldest first.
class FakeCommentsRepository implements CommentsRepository {
  /// Comments by thread, oldest first.
  final Map<CommentThread, List<Comment>> threads = {};

  /// While set, every addComment call fails with this error.
  Object? addError;

  /// The comments the reader likes.
  final Set<String> liked = {};

  /// While set, liking or unliking fails with this error.
  Object? likeError;

  /// How many pages the app asked for, by thread.
  final Map<CommentThread, int> fetchCalls = {};

  @override
  Future<List<Comment>> fetchPage(CommentThread thread, {Comment? after}) async {
    fetchCalls[thread] = (fetchCalls[thread] ?? 0) + 1;
    final comments = threads[thread] ?? [];
    final start = after == null ? 0 : comments.indexWhere((comment) => comment.id == after.id) + 1;
    return comments.skip(start).take(commentsPageSize).toList();
  }

  @override
  Future<Comment> addComment(CommentThread thread, String body) async {
    final error = addError;
    if (error != null) throw error;
    final comment = sampleComment(
      id: 'new-${threads[thread]?.length ?? 0}',
      body: body,
      authorId: FakeAuthService.userId,
      authorName: FakeProfileRepository.defaultProfile.fullName,
    );
    threads.putIfAbsent(thread, () => []).add(comment);
    return comment;
  }

  @override
  Future<void> likeComment(String commentId) async {
    if (likeError case final error?) throw error;
    liked.add(commentId);
  }

  @override
  Future<void> unlikeComment(String commentId) async {
    if (likeError case final error?) throw error;
    liked.remove(commentId);
  }
}

/// A comment by Ravi, made [minutesAgo] minutes ago. Its text is [body], or "Comment [id]" without it.
Comment sampleComment({
  required String id,
  String? body,
  int replyCount = 0,
  int likeCount = 0,
  bool likedByMe = false,
  int minutesAgo = 5,
  String authorId = 'b0000000-0000-0000-0000-000000000002',
  String authorName = 'Ravi Meena',
}) =>
    Comment(
      id: id,
      body: body ?? 'Comment $id',
      createdAt: DateTime.now().subtract(Duration(minutes: minutesAgo)),
      authorId: authorId,
      authorName: authorName,
      replyCount: replyCount,
      likeCount: likeCount,
      likedByMe: likedByMe,
    );
