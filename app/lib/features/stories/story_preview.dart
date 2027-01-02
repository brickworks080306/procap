import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/decode_width.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import 'stories_repository.dart';
import 'story_video.dart';
import 'story_viewer_screen.dart';

/// A story that a chat message answers, or null once it has expired, was deleted or cannot be seen. Kept until it
/// expires, or until its link is about to, so scrolling the chat does not ask again.
final liveStoryProvider = FutureProvider.autoDispose.family<LiveStory?, String>((ref, storyId) async {
  final live = await ref.watch(storiesRepositoryProvider).fetchLive(storyId);
  if (live == null || !ref.mounted) return live;
  final left = live.expiresAt.difference(DateTime.now());
  const linkLife = Duration(minutes: 50);
  final keep = ref.keepAlive();
  final refresh = Timer(left < linkLife ? left : linkLife, () {
    keep.close();
    ref.invalidateSelf();
  });
  ref.onDispose(refresh.cancel);
  return live;
});

/// A small picture of the story above a reply to it, while the story is live, like Instagram; tap to watch it.
class StoryPreview extends ConsumerWidget {
  const StoryPreview({super.key, required this.storyId});

  final String storyId;

  static const _width = 96.0;
  static const _height = 150.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(liveStoryProvider(storyId)).value;
    if (live == null) return const SizedBox.shrink();
    final author = live.author;
    final story = author.stories.single;
    final l10n = AppLocalizations.of(context);
    final myId = ref.watch(authServiceProvider).currentUserId;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.x1),
      child: Semantics(
        // Its own button, apart from the message's words.
        container: true,
        button: true,
        label: author.authorId == myId ? l10n.yourStory : l10n.storyOf(author.name),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              // Already seen: they replied to it, or it is their own.
              builder: (_) => StoryViewerScreen(authors: [author], start: author, myId: myId, onSeen: (_) {}),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.inner),
            child: Container(
              width: _width,
              height: _height,
              color: procapNavy,
              child: story.isVideo
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        // Its first frame, still. Safari draws one only when told which moment to show.
                        StoryVideo(url: kIsWeb ? '${story.mediaUrl}#t=0.1' : story.mediaUrl, onReady: (_) {}, paused: true),
                        const Icon(Icons.play_circle_outline, size: 36, color: Colors.white),
                      ],
                    )
                  : Image.network(
                      story.mediaUrl,
                      fit: BoxFit.cover,
                      cacheWidth: decodeWidth(context, _width),
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: Colors.white),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
