import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/emoji_button.dart';
import '../../l10n/app_localizations.dart';
import 'feed_repository.dart';
import 'new_post_screen.dart';
import 'post.dart';
import '../../core/widgets/app_sheet.dart';

/// Opens the sheet where the author changes their post's text, as Instagram's "Edit" on a caption. Photos stay as
/// they are. Returns the post as saved, or null if nothing changed or the sheet was closed.
Future<Post?> showEditPostSheet(BuildContext context, Post post) => showAppSheet<Post>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditPostSheet(post: post),
    );

class _EditPostSheet extends ConsumerStatefulWidget {
  const _EditPostSheet({required this.post});

  final Post post;

  @override
  ConsumerState<_EditPostSheet> createState() => _EditPostSheetState();
}

class _EditPostSheetState extends ConsumerState<_EditPostSheet> {
  late final _text = TextEditingController(text: widget.post.body ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// A post with photos may lose its text; a text-only post may not.
  bool get _canSave => !_saving && (_text.text.trim().isNotEmpty || widget.post.photos.isNotEmpty);

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final text = _text.text.trim();
    final body = text.isEmpty ? null : text;
    if (body == widget.post.body) {
      navigator.pop();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await ref.read(feedRepositoryProvider).editPost(widget.post.id, body);
      if (saved != null) {
        navigator.pop(saved);
        return;
      }
      if (mounted) setState(() => _error = l10n.postCannotBeEdited);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      // Keeps the text box and Save above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Spacing.x3,
            children: [
              Text(l10n.editPost, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              TextField(
                controller: _text,
                autofocus: true,
                enabled: !_saving,
                minLines: 3,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [CodePointLimitFormatter(maxPostLength)],
                decoration: InputDecoration(
                  hintText: l10n.newPostHint,
                  errorText: _error,
                  errorMaxLines: 3,
                  suffixIcon: EmojiButton(controller: _text, maxLength: maxPostLength, onChanged: (_) => setState(() => _error = null)),
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
              FilledButton.icon(
                onPressed: _canSave ? _save : null,
                icon: _saving ? const ButtonSpinner() : const Icon(Icons.check),
                label: Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
