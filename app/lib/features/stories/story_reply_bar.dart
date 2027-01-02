import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/random_uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../chat/chat_message.dart';
import '../chat/chat_repository.dart';

/// "Send message…" under someone's story, like Instagram: the reply goes to the chat with them. [onWriting] says when
/// the reader starts and stops writing, so the story can wait.
class StoryReplyBar extends ConsumerStatefulWidget {
  const StoryReplyBar({super.key, required this.storyId, required this.authorId, required this.onWriting});

  final String storyId;
  final String authorId;
  final ValueChanged<bool> onWriting;

  @override
  ConsumerState<StoryReplyBar> createState() => _StoryReplyBarState();
}

class _StoryReplyBarState extends ConsumerState<StoryReplyBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _sending = false;

  /// How the last send went, above the box: a snack bar would cover it.
  String? _result;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => widget.onWriting(_focus.hasFocus));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    final me = ref.read(authServiceProvider).currentUserId;
    if (body.isEmpty || me == null || _sending) return;
    final l10n = AppLocalizations.of(context);
    final chats = ref.read(chatRepositoryProvider);
    setState(() {
      _sending = true;
      _result = null;
    });
    try {
      await chats.send(ChatMessage(
        id: randomUuid(),
        conversationId: await chats.startDirectChat(widget.authorId),
        senderId: me,
        body: body,
        storyId: widget.storyId,
        createdAt: DateTime.now().toUtc(),
        status: MessageStatus.sending,
      ));
      if (!mounted) return;
      _result = l10n.messageSentLabel;
      _text.clear();
      _focus.unfocus();
    } catch (error) {
      // What they wrote stays in the box, to try again.
      _result = friendlyErrorMessage(error, l10n);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: Spacing.x2,
      children: [
        if (_result case final result?)
          Semantics(
            liveRegion: true,
            child: Text(result, style: darkTheme.textTheme.bodyMedium?.copyWith(color: Colors.white)),
          ),
        Row(
          spacing: Spacing.x2,
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                readOnly: _sending,
                maxLength: 1000,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: l10n.storyReplyHint, counterText: ''),
              ),
            ),
            IconButton.filled(
              tooltip: l10n.sendButton,
              style: IconButton.styleFrom(minimumSize: const Size.square(48)),
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ],
    );
  }
}
