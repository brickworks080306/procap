import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../feed/post_card.dart';
import '../profile/profile_photo.dart';
import 'community_group.dart';
import 'groups_providers.dart';
import 'thread_tile.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/emoji_button.dart';

/// One thread: its question, upvote, the replies (oldest first) and a box to reply.
class ThreadScreen extends ConsumerStatefulWidget {
  const ThreadScreen({super.key, required this.groupId, required this.threadId});

  final String groupId;
  final String threadId;

  @override
  ConsumerState<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends ConsumerState<ThreadScreen> {
  final _replyController = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _reply() async {
    final body = _replyController.text.trim();
    if (body.isEmpty || _sending) return;
    final l10n = AppLocalizations.of(context);
    // Taken now: if the person leaves while the reply saves, ref can no longer be used.
    final threads = ref.read(groupThreadsProvider(widget.groupId).notifier);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(threadRepliesProvider(widget.threadId).notifier).add(body);
      threads.updateWhere((thread) => thread.id == widget.threadId, (thread) => thread.withReplyAdded());
      if (!mounted) return;
      _replyController.clear();
      // With replies still to load, the new one shows when the last page does; say so, or people post it twice.
      if (ref.read(threadRepliesProvider(widget.threadId)).value?.hasMore == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.replyPostedBelow)));
      }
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
    // The upvote shown is the list's copy, so both stay the same; the thread itself loads on its own if not listed.
    final listed = ref.watch(groupThreadsProvider(widget.groupId)).value?.items.where((thread) => thread.id == widget.threadId).firstOrNull;
    final thread = listed ?? ref.watch(groupThreadProvider(widget.threadId)).value;
    final replies = ref.watch(threadRepliesProvider(widget.threadId));
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(Spacing.x3, Spacing.x2, Spacing.x3, Spacing.x2 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error case final error?) Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: const [CodePointLimitFormatter(2000)],
                      decoration: InputDecoration(
                        hintText: l10n.writeReply,
                        hintMaxLines: 1,
                        suffixIcon: EmojiButton(controller: _replyController, maxLength: 2000, onChanged: (_) => setState(() {})),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: Spacing.x2),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                    onPressed: _replyController.text.trim().isEmpty || _sending ? null : _reply,
                    icon: _sending ? const ButtonSpinner() : const Icon(Icons.send),
                    label: Text(l10n.sendButton),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: thread == null
          ? const SkeletonList()
          : ListView(
              padding: const EdgeInsets.all(Spacing.x4),
              children: [
                Text(thread.title, style: theme.textTheme.titleLarge),
                Text(
                  '${thread.authorName} · ${postTimeLabel(thread.createdAt, DateTime.now(), l10n, Localizations.localeOf(context).toLanguageTag())}',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                if (thread.body case final body?) ...[const SizedBox(height: Spacing.x2), Text(body, style: theme.textTheme.bodyLarge)],
                Align(alignment: Alignment.centerLeft, child: UpvoteButton(thread: thread)),
                const Divider(),
                ...switch (replies) {
                  AsyncValue(:final value?) when value.items.isEmpty => [Text(l10n.noRepliesYet, style: theme.textTheme.bodyLarge)],
                  AsyncValue(:final value?) => [
                      for (final reply in value.items) _ReplyTile(reply: reply),
                      LoadMoreFooter(
                        hasMore: value.hasMore,
                        error: value.loadMoreError,
                        onLoadMore: ref.read(threadRepliesProvider(widget.threadId).notifier).loadMore,
                      ),
                    ],
                  AsyncValue(:final error?) => [Text(friendlyErrorMessage(error, l10n))],
                  _ => [const SkeletonList()],
                },
              ],
            ),
    );
  }
}

class _ReplyTile extends StatelessWidget {
  const _ReplyTile({required this.reply});

  final ThreadReply reply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileAvatar(photoPath: reply.authorPhotoPath, radius: 18),
          const SizedBox(width: Spacing.x2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reply.authorName, style: theme.textTheme.titleSmall),
                Text(reply.body, style: theme.textTheme.bodyLarge),
                Text(
                  postTimeLabel(reply.createdAt, DateTime.now(), l10n, Localizations.localeOf(context).toLanguageTag()),
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
