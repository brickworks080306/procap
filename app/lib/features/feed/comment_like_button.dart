import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'comments_repository.dart';

/// A heart that likes a comment, like Instagram's, with the like count under it. It turns red at once and goes back
/// with a friendly message if the like cannot be saved.
class CommentLikeButton extends ConsumerStatefulWidget {
  const CommentLikeButton({super.key, required this.commentId, required this.liked, required this.count});

  final String commentId;
  final bool liked;
  final int count;

  @override
  ConsumerState<CommentLikeButton> createState() => _CommentLikeButtonState();
}

class _CommentLikeButtonState extends ConsumerState<CommentLikeButton> {
  late bool _liked = widget.liked;
  late int _count = widget.count;

  Future<void> _toggle() async {
    final liked = !_liked;
    setState(() {
      _liked = liked;
      _count += liked ? 1 : -1;
    });
    final repository = ref.read(commentsRepositoryProvider);
    try {
      await (liked ? repository.likeComment(widget.commentId) : repository.unlikeComment(widget.commentId));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _liked = !liked;
        _count += liked ? -1 : 1;
      });
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    // Heart and count in one 48 dp target, short enough to sit beside a notification.
    return Tooltip(
      message: l10n.like,
      child: Semantics(
        button: true,
        toggled: _liked,
        child: InkResponse(
          onTap: _toggle,
          radius: 24,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_liked ? Icons.favorite : Icons.favorite_border, size: 20, color: _liked ? likeRed : muted),
                if (_count > 0)
                  Semantics(
                    label: l10n.likeCount(_count),
                    excludeSemantics: true,
                    child: Text('$_count', style: theme.textTheme.labelSmall?.copyWith(color: muted)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
