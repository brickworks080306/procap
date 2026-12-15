import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../feed/photo_feed_controller.dart';
import '../feed/post_card.dart';
import '../profile/profile_photo.dart';

/// A post shared in a chat, as Instagram shows it: the author, the first photo and the start of the text; tap to open
/// the post. A post the reader cannot see (removed, or its author's account gone) says it is unavailable.
class SharedPostCard extends ConsumerWidget {
  const SharedPostCard({super.key, required this.postId});

  final String postId;

  static const _width = 230.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shared = ref.watch(sharedPostProvider(postId));
    final post = shared.value?.items.firstOrNull;
    if (shared.isLoading && post == null) {
      // The card's own shape (most shared posts have a photo), so the chat does not jump when the post arrives.
      return const Padding(
        padding: EdgeInsets.only(bottom: Spacing.x1),
        child: SizedBox(
          width: _width,
          child: Skeleton(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.all(Spacing.x2),
                  child: Row(children: [SkeletonBox(height: 28, circle: true), SizedBox(width: Spacing.x2), SkeletonBox(width: 120, height: 14)]),
                ),
                SkeletonBox(width: _width, height: _width),
                Padding(padding: EdgeInsets.all(Spacing.x2), child: SkeletonBox(width: 180, height: 14)),
              ],
            ),
          ),
        ),
      );
    }
    if (post == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Spacing.x1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.hide_image_outlined, size: 18, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: Spacing.x2),
            Flexible(
              child: Text(l10n.sharedPostUnavailable, style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
            ),
          ],
        ),
      );
    }
    final photo = post.photos.firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.x1),
      child: Semantics(
        // Its own node, so the card stays a button of its own inside the message bubble.
        container: true,
        button: true,
        label: [l10n.sharedPostBy(post.authorName), ?post.body].join('. '),
        excludeSemantics: true,
        child: Material(
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.card - 4),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SharedPostScreen(postId: postId))),
            child: SizedBox(
              width: _width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Spacing.x2),
                    child: Row(
                      children: [
                        ProfileAvatar(photoPath: post.authorPhotoPath, radius: 14),
                        const SizedBox(width: Spacing.x2),
                        Expanded(
                          child: Text(
                            post.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (photo != null)
                    AspectRatio(
                      aspectRatio: 1,
                      child: Image.network(
                        photo.previewUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(color: theme.colorScheme.surfaceContainerHighest),
                      ),
                    ),
                  if (post.body case final body?)
                    Padding(
                      padding: const EdgeInsets.all(Spacing.x2),
                      child: Text(body, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The shared post on its own page, with its likes, comments, share and save working as in the feed.
class SharedPostScreen extends ConsumerWidget {
  const SharedPostScreen({super.key, required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final post = ref.watch(sharedPostProvider(postId)).value?.items.firstOrNull;
    return Scaffold(
      appBar: AppBar(),
      body: switch (ref.watch(sharedPostProvider(postId))) {
        AsyncData() when post == null => Center(child: Text(l10n.sharedPostUnavailable)),
        AsyncData() => ListView(
            children: [PostCard(post: post!, feedTag: null, list: (ref) => ref.read(sharedPostProvider(postId).notifier))],
          ),
        _ => const PostCardSkeleton(),
      },
    );
  }
}
