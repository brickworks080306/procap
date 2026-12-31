import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/emoji_button.dart';
import '../../l10n/app_localizations.dart';
import 'comment.dart';
import 'comment_tile.dart';
import 'comments_controller.dart';
import 'feed_controller.dart';
import '../../core/widgets/empty_state.dart';

/// The longest comment or reply, in characters: the same limit as the database.
const maxCommentLength = 1000;

/// A post's comments, oldest first, with replies under each comment, and a box at the bottom to write one,
/// like Facebook. Tapping Reply on a comment makes the next comment a reply to it.
class CommentsScreen extends ConsumerStatefulWidget {
  const CommentsScreen({super.key, required this.postId, this.feedTag});

  final String postId;

  /// The tag page the comments were opened from (null for Home), whose comment count goes up with each comment.
  final String? feedTag;

  @override
  ConsumerState<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends ConsumerState<CommentsScreen> {
  final _bodyController = TextEditingController();
  final _bodyFocus = FocusNode();
  final Set<String> _expandedReplies = {};
  Comment? _replyingTo;
  bool _sending = false;
  String? _error;

  CommentThread get _postThread => (postId: widget.postId, parentId: null);

  @override
  void dispose() {
    _bodyController.dispose();
    _bodyFocus.dispose();
    super.dispose();
  }

  void _replyTo(Comment comment) {
    setState(() => _replyingTo = comment);
    _bodyFocus.requestFocus();
  }

  Future<void> _send() async {
    final body = _bodyController.text.trim();
    if (body.isEmpty || _sending) return;
    final l10n = AppLocalizations.of(context);
    final replyingTo = _replyingTo;
    final thread = (postId: widget.postId, parentId: replyingTo?.id);
    // Taken now: if the person leaves while the comment saves, ref can no longer be used.
    final feed = ref.read(feedProvider(widget.feedTag).notifier);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(commentsProvider(thread).notifier).add(body);
      feed.commentAdded(widget.postId);
      if (!mounted) return;
      _bodyController.clear();
      setState(() {
        _replyingTo = null;
        if (replyingTo != null) _expandedReplies.add(replyingTo.id);
      });
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final comments = ref.watch(commentsProvider(_postThread));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.comments)),
      bottomNavigationBar: _composer(l10n, theme),
      body: switch (comments) {
        AsyncValue(:final value?) => _commentList(value, l10n, theme),
        AsyncValue(:final error?) => ListView(
            padding: const EdgeInsets.all(Spacing.x6),
            children: [
              Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge),
              TextButton(onPressed: () => ref.invalidate(commentsProvider(_postThread)), child: Text(l10n.tryAgain)),
            ],
          ),
        _ => const SkeletonList(),
      },
    );
  }

  Widget _commentList(CommentsState state, AppLocalizations l10n, ThemeData theme) {
    final comments = state.comments;
    if (comments.isEmpty) {
      return Center(child: EmptyState(icon: Icons.chat_bubble_outline_rounded, text: l10n.commentsEmpty));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(Spacing.x4),
      itemCount: comments.length + 1,
      itemBuilder: (context, index) {
        if (index < comments.length) {
          final comment = comments[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: Spacing.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommentTile(comment: comment, onReply: () => _replyTo(comment)),
                if (_expandedReplies.contains(comment.id))
                  _Replies(thread: (postId: widget.postId, parentId: comment.id), onReply: () => _replyTo(comment))
                else if (comment.replyCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: Spacing.x8 + Spacing.x2),
                    child: TextButton(
                      style: inlineTextButtonStyle,
                      onPressed: () => setState(() => _expandedReplies.add(comment.id)),
                      child: Text(l10n.viewReplies(comment.replyCount)),
                    ),
                  ),
              ],
            ),
          );
        }
        if (state.loadMoreError case final error?) {
          return Column(
            children: [
              Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
              TextButton(onPressed: () => ref.read(commentsProvider(_postThread).notifier).loadMore(), child: Text(l10n.tryAgain)),
            ],
          );
        }
        if (!state.hasMore) return const SizedBox.shrink();
        // Built only when it scrolls near the screen: that is the moment to load the next page.
        WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(commentsProvider(_postThread).notifier).loadMore());
        return const SkeletonList(rows: 1);
      },
    );
  }

  Widget _composer(AppLocalizations l10n, ThemeData theme) {
    final replyingTo = _replyingTo;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x2 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error case final error?)
              Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            if (replyingTo != null)
              Row(
                children: [
                  Expanded(child: Text(l10n.replyingTo(replyingTo.authorName), style: theme.textTheme.bodyMedium)),
                  IconButton(
                    tooltip: l10n.cancelReply,
                    onPressed: () => setState(() => _replyingTo = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _bodyController,
                    focusNode: _bodyFocus,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [CodePointLimitFormatter(maxCommentLength)],
                    decoration: InputDecoration(
                      hintText: l10n.writeComment,
                      hintMaxLines: 1,
                      suffixIcon: EmojiButton(
                        controller: _bodyController,
                        maxLength: maxCommentLength,
                        onChanged: (_) => setState(() => _error = null),
                      ),
                    ),
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                const SizedBox(width: Spacing.x2),
                FilledButton.icon(
                  // Beside the text box, like WhatsApp, so not full width.
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  onPressed: _bodyController.text.trim().isEmpty || _sending ? null : _send,
                  icon: _sending ? const ButtonSpinner() : const Icon(Icons.send),
                  label: Text(l10n.sendButton),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The replies to one comment, indented under it, with "View more replies" when there are more.
class _Replies extends ConsumerWidget {
  const _Replies({required this.thread, required this.onReply});

  final CommentThread thread;

  /// Replies answer the top-level comment, so replying to a reply replies to its comment (like Facebook).
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final replies = ref.watch(commentsProvider(thread));
    return Padding(
      padding: const EdgeInsets.only(left: Spacing.x8 + Spacing.x2, top: Spacing.x2),
      child: switch (replies) {
        AsyncValue(:final value?) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final reply in value.comments) CommentTile(comment: reply, onReply: onReply),
              if (value.loadMoreError case final error?) Text(friendlyErrorMessage(error, l10n)),
              if (value.hasMore)
                TextButton(
                  style: inlineTextButtonStyle,
                  onPressed: () => ref.read(commentsProvider(thread).notifier).loadMore(),
                  child: Text(l10n.viewMoreReplies),
                ),
            ],
          ),
        AsyncValue(:final error?) => TextButton(
            onPressed: () => ref.invalidate(commentsProvider(thread)),
            child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'),
          ),
        _ => const SkeletonList(rows: 1),
      },
    );
  }
}
