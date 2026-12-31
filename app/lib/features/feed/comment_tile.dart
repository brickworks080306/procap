import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../moderation/report_repository.dart';
import '../moderation/report_sheet.dart';
import '../profile/profile_photo.dart';
import 'comment.dart';
import 'comment_like_button.dart';
import 'post_card.dart';

/// One comment as a speech bubble with the author's photo, like Facebook, and a Reply button under it.
/// A heart on the right likes it, like Instagram's. Long-pressing someone else's comment reports it.
class CommentTile extends ConsumerWidget {
  const CommentTile({super.key, required this.comment, required this.onReply});

  final Comment comment;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isMine = comment.authorId == ref.watch(authServiceProvider).currentUserId;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    void openAuthor() => context.push('/home/people/${comment.authorId}');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: comment.authorName,
          excludeSemantics: true,
          child: GestureDetector(onTap: openAuthor, child: ProfileAvatar(photoPath: comment.authorPhotoPath, radius: 18)),
        ),
        const SizedBox(width: Spacing.x2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Long press to report, like a WhatsApp message.
              GestureDetector(
                onLongPress: isMine ? null : () => showReportSheet(context, ref, ReportSubject.comment, comment.id),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    // White on the grey page, like Facebook's comment bubbles.
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(Radii.container),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(comment.authorName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        Text(comment.body, style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ),
                ),
              ),
              // Wraps on narrow screens and with long Hindi words instead of running off the edge.
              Wrap(
                spacing: Spacing.x2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    postTimeLabel(comment.createdAt, DateTime.now(), l10n, locale),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  TextButton(style: inlineTextButtonStyle, onPressed: onReply, child: Text(l10n.reply)),
                ],
              ),
            ],
          ),
        ),
        CommentLikeButton(commentId: comment.id, liked: comment.likedByMe, count: comment.likeCount),
      ],
    );
  }
}
