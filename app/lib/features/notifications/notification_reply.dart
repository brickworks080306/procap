import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/emoji_button.dart';
import '../../l10n/app_localizations.dart';
import '../feed/comment.dart';
import '../feed/comments_repository.dart';
import '../feed/comments_screen.dart';
import 'app_notification.dart';

/// Reply to a comment straight from its notification, like Instagram: a box with Send, then "Reply sent".
/// A reply to a reply joins the same thread, since replies are one level deep.
Future<void> replyFromNotification(BuildContext context, {required String postId, required NotifiedComment comment, required String name}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final sent = await showAppSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _ReplyBox(thread: (postId: postId, parentId: comment.parentId ?? comment.id), name: name),
  );
  if (sent == true) messenger.showSnackBar(SnackBar(content: Text(l10n.replySent)));
}

class _ReplyBox extends ConsumerStatefulWidget {
  const _ReplyBox({required this.thread, required this.name});

  final CommentThread thread;
  final String name;

  @override
  ConsumerState<_ReplyBox> createState() => _ReplyBoxState();
}

class _ReplyBoxState extends ConsumerState<_ReplyBox> {
  final _controller = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(commentsRepositoryProvider).addComment(widget.thread, body);
      if (mounted) Navigator.pop(context, true);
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x4 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.replyingTo(widget.name), style: theme.textTheme.titleSmall),
            const SizedBox(height: Spacing.x2),
            if (_error case final error?) ...[
              Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
              const SizedBox(height: Spacing.x2),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: const [CodePointLimitFormatter(maxCommentLength)],
                    decoration: InputDecoration(
                      hintText: l10n.writeReply,
                      suffixIcon: EmojiButton(
                        controller: _controller,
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
                  onPressed: _controller.text.trim().isEmpty || _sending ? null : _send,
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
