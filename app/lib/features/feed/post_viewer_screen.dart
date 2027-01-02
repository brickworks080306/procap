import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'boost_post_sheet.dart';
import '../auth/auth_service.dart';
import 'feed_repository.dart';
import 'my_post_menu.dart';
import 'photo_feed_controller.dart';
import 'post.dart';
import 'post_photos.dart';

/// The grid's photo posts full screen, dark like Instagram: swipe up for the next one, in the grid's order. Likes
/// are shared with the grid.
class PostViewerScreen extends ConsumerStatefulWidget {
  const PostViewerScreen({super.key, required this.initialPostId, this.grid = everyonesPhotos});

  final String initialPostId;

  /// The grid the post was tapped in; the viewer scrolls through the same posts.
  final PostGrid grid;

  @override
  ConsumerState<PostViewerScreen> createState() => _PostViewerScreenState();
}

class _PostViewerScreenState extends ConsumerState<PostViewerScreen> {
  late final PageController _pages = PageController(
    initialPage: (ref.read(photoFeedProvider(widget.grid)).value?.items ?? const <Post>[]).indexWhere((post) => post.id == widget.initialPostId).clamp(0, 1 << 30),
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(photoFeedProvider(widget.grid)).value;
    final posts = feed?.items ?? const <Post>[];
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: PageView.builder(
          controller: _pages,
          scrollDirection: Axis.vertical,
          itemCount: posts.length,
          onPageChanged: (index) {
            // Near the end, bring the next page of the feed.
            if (index >= posts.length - 2 && (feed?.hasMore ?? false)) {
              ref.read(photoFeedProvider(widget.grid).notifier).loadMore();
            }
          },
          itemBuilder: (context, index) => _PostPage(post: posts[index], grid: widget.grid),
        ),
      ),
    );
  }
}

class _PostPage extends ConsumerWidget {
  const _PostPage({required this.post, required this.grid});

  final Post post;
  final PostGrid grid;

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, AppLocalizations.of(context)))));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final body = post.body;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView(
          children: [
            for (final (index, photo) in post.photos.indexed)
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (context) => PhotoViewerScreen(
                      photos: post.photos,
                      initialIndex: index,
                    ),
                  ),
                ),
                child: FullScreenPhoto(photo: photo),
              ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Spacing.x4,
                  Spacing.x8,
                  Spacing.x2,
                  Spacing.x4,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: () {
                              Navigator.of(context).pop();
                              context.push('/home/people/${post.authorId}');
                            },
                            child: Text(
                              post.authorName,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          if (body != null) ...[
                            const SizedBox(height: Spacing.x1),
                            Text(
                              body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                          OwnPostButtons(post: post),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l10n.like,
                          isSelected: post.likedByMe,
                          icon: const Icon(Icons.favorite_border, size: 30),
                          selectedIcon: Icon(
                            Icons.favorite,
                            size: 30,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => ref
                              .read(photoFeedProvider(grid).notifier)
                              .toggleLike(post)
                              .catchError((Object error) {
                                if (context.mounted) _showError(context, error);
                              }),
                        ),
                        Text('${post.likeCount}'),
                        const SizedBox(height: Spacing.x2),
                        IconButton(
                          tooltip: l10n.comments,
                          icon: const Icon(
                            Icons.mode_comment_outlined,
                            size: 28,
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                            context.push('/home/posts/${post.id}/comments');
                          },
                        ),
                        Text('${post.commentCount}'),
                        const SizedBox(height: Spacing.x2),
                        IconButton(
                          tooltip: post.savedByMe ? l10n.unsavePost : l10n.savePost,
                          isSelected: post.savedByMe,
                          icon: const Icon(Icons.bookmark_border, size: 28),
                          selectedIcon: const Icon(Icons.bookmark, size: 28),
                          onPressed: () => ref
                              .read(photoFeedProvider(grid).notifier)
                              .toggleSave(post)
                              .catchError((Object error) {
                                if (context.mounted) _showError(context, error);
                              }),
                        ),
                        // Your own post: Edit, Archive and Delete, where Instagram puts them on a reel.
                        if (post.authorId == ref.watch(authServiceProvider).currentUserId) ...[
                          const SizedBox(height: Spacing.x2),
                          IconButton(
                            tooltip: l10n.moreOptions,
                            icon: const Icon(Icons.more_horiz, size: 28),
                            onPressed: () {
                              final list = ref.read(photoFeedProvider(grid).notifier);
                              showMyPostMenu(
                                context,
                                ref,
                                post: post,
                                remove: () => list.removeWhere((item) => item.id == post.id),
                                edited: list.postEdited,
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
