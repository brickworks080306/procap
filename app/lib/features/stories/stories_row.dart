import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/decode_width.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/friendly_error_message.dart';
import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/video_picker.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../levels/level_path.dart';
import '../levels/person_level.dart';
import '../profile/profile_photo.dart';
import '../profile/profile_providers.dart';
import 'stories_repository.dart';
import 'story_editor_screen.dart';
import 'story_shapes.dart';
import 'story_viewer_screen.dart';

/// The Stories row's people with live stories; fetched again whenever Home opens or is refreshed.
final storiesRowProvider = FutureProvider.autoDispose<List<StoryAuthor>>((ref) {
  final myId = ref.watch(authServiceProvider).currentUserId;
  return myId == null ? Future.value(const []) : ref.watch(storiesRepositoryProvider).fetchRow(myId);
});

/// The size of a story shape in the row.
const _shapeWidth = 64.0;
const _shapeHeight = 76.0;

/// How strongly a story already watched shows: its photo, tile and name.
const _seenAlpha = 0.6;

/// The top of Home, as the design: your story as a map pin with a + (add a story, or watch yours), then a house per
/// person you follow with a live story. Unseen stories have a bright outline; seen ones fade, like Instagram.
class StoriesRow extends ConsumerWidget {
  const StoriesRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myId = ref.watch(authServiceProvider).currentUserId;
    final authors = ref.watch(storiesRowProvider).value ?? const [];
    final mine = authors.where((author) => author.authorId == myId).firstOrNull;
    final others = [
      for (final author in authors)
        if (author.authorId != myId) author,
    ];

    Future<void> watch(StoryAuthor author) async {
      final repository = ref.read(storiesRepositoryProvider);
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => StoryViewerScreen(
            authors: [?mine, ...others],
            start: author,
            myId: myId,
            // Best effort: a view that fails to save only means the outline stays bright.
            onSeen: (story) => repository.markSeen(story.id).ignore(),
          ),
        ),
      );
      ref.invalidate(storiesRowProvider);
    }

    return SizedBox(
      height: _shapeHeight + 40,
      // A lazy row, so only the shapes on screen load their photos.
      child: CustomScrollView(
        scrollDirection: Axis.horizontal,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x2),
            sliver: SliverList.builder(
              itemCount: others.length + 1,
              itemBuilder: (context, index) => index == 0
                  ? _YourStory(mine: mine, onWatch: mine == null ? null : () => watch(mine))
                  : _StoryHouse(author: others[index - 1], onTap: () => watch(others[index - 1])),
            ),
          ),
        ],
      ),
    );
  }
}

/// Takes or picks a photo, which the person can draw and write on, or records or picks a video, and adds it to their
/// story. Says how it went in a snack bar.
Future<void> addToStory(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final choice = await _chooseStoryMedia(context);
  if (choice == null || !context.mounted) return;
  final userId = ref.read(authServiceProvider).currentUserId!;
  try {
    if (choice.isVideo) {
      final video = await ref.read(videoPickerProvider).pick(choice.source);
      if (video == null) return;
      messenger.showSnackBar(SnackBar(content: Text(l10n.postingStory)));
      await ref.read(storiesRepositoryProvider).postVideo(userId: userId, video: video);
    } else {
      final photo = await pickPhoto(context, maxDimension: 1600, source: choice.source);
      if (photo == null || !context.mounted) return;
      // Marker and text go on in the editor; closing it adds nothing.
      final edited = await Navigator.of(
        context,
        rootNavigator: true,
      ).push<Uint8List>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => StoryEditorScreen(photo: photo)));
      if (edited == null) return;
      await ref.read(storiesRepositoryProvider).post(userId: userId, photo: edited);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.storyPosted)));
    ref.invalidate(storiesRowProvider);
  } on UnsupportedPhotoException {
    messenger.showSnackBar(SnackBar(content: Text(l10n.photoNotSupported)));
  } catch (error) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(videoProblemMessage(error, l10n) ?? friendlyErrorMessage(error, l10n))));
  }
}

/// What a story can start from, as on Instagram: a photo or a video, from the camera or the gallery.
enum _StoryMedia {
  photoCamera(ImageSource.camera, isVideo: false),
  photoGallery(ImageSource.gallery, isVideo: false),
  videoCamera(ImageSource.camera, isVideo: true),
  videoGallery(ImageSource.gallery, isVideo: true);

  const _StoryMedia(this.source, {required this.isVideo});

  final ImageSource source;
  final bool isVideo;
}

Future<_StoryMedia?> _chooseStoryMedia(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showAppSheet<_StoryMedia>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (choice, icon, label) in [
            (_StoryMedia.photoCamera, Icons.photo_camera_outlined, l10n.takePhoto),
            (_StoryMedia.photoGallery, Icons.photo_library_outlined, l10n.choosePhoto),
            (_StoryMedia.videoCamera, Icons.videocam_outlined, l10n.recordVideo),
            (_StoryMedia.videoGallery, Icons.video_library_outlined, l10n.chooseVideo),
          ])
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, choice)),
        ],
      ),
    ),
  );
}

/// How long ago a story was posted, short as the design: "45m", "2h".
String storyAge(DateTime createdAt, DateTime now, AppLocalizations l10n) {
  final age = now.difference(createdAt);
  return age.inHours < 1 ? l10n.storyAgeMinutes(age.inMinutes) : l10n.storyAgeHours(age.inHours);
}

/// A photo cut to [shape] with its outline drawn over it, a name under it, and one tap target for the whole thing.
/// With [hollow], the shape is a solid hollow pin instead, and the photo shows through the round hole in its head.
class _ShapedStory extends StatelessWidget {
  const _ShapedStory({
    required this.shape,
    required this.photo,
    required this.outline,
    this.outlineBottom,
    required this.name,
    required this.semanticLabel,
    required this.onTap,
    this.faded = false,
    this.hollow = false,
  });

  final Path Function(Size size) shape;
  final Widget photo;
  final Color outline;

  /// The hollow pin shades from [outline] at the top to this at the bottom.
  final Color? outlineBottom;
  final String name;
  final String semanticLabel;
  final VoidCallback onTap;

  /// Everything already seen: the caller dims the photo and outline, this dims the name. Drawn directly rather than
  /// through an Opacity layer, which would cost an offscreen pass per story on every frame the row is on screen.
  final bool faded;
  final bool hollow;

  /// The photo in the pin's hole, leaving a thin gap inside the ring, like Instagram's story ring.
  static const _holePhoto = _shapeWidth * pinHoleRadius * 2 - 6;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    excludeSemantics: true,
    child: InkResponse(
      onTap: onTap,
      radius: _shapeWidth * 0.7,
      child: SizedBox(
        width: _shapeWidth + 14,
        child: Column(
          children: [
            if (hollow)
              CustomPaint(
                painter: ShapeOutline(
                  hollowPinPath,
                  colour: outline,
                  bottomColour: outlineBottom,
                  fill: true,
                  shadow: true,
                ),
                child: SizedBox(
                  width: _shapeWidth,
                  height: _shapeHeight,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: (_shapeWidth - _holePhoto) / 2),
                      child: ClipOval(
                        child: SizedBox.square(dimension: _holePhoto, child: photo),
                      ),
                    ),
                  ),
                ),
              )
            else
              CustomPaint(
                foregroundPainter: ShapeOutline(shape, colour: outline, width: 2.5),
                child: ClipPath(
                  clipper: ShapeClipper(shape),
                  child: SizedBox(width: _shapeWidth, height: _shapeHeight, child: photo),
                ),
              ),
            const SizedBox(height: 5),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: faded ? Theme.of(context).colorScheme.onSurface.withValues(alpha: _seenAlpha) : null,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A person's profile photo filling its shape, or their initials when they have none.
class _Face extends ConsumerWidget {
  const _Face({required this.name, required this.photoPath, this.faded = false});

  final String name;
  final String? photoPath;

  /// Dimmed, for a person whose stories are all seen.
  final bool faded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ProcapColors.of(context);
    final path = photoPath;
    final url = path == null ? null : ref.watch(photoUrlProvider(path)).value;
    if (url != null) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.4),
        cacheWidth: decodeWidth(context, _shapeHeight), // cover in a tall shape: a square photo is drawn this wide
        gaplessPlayback: true,
        opacity: faded ? const AlwaysStoppedAnimation(_seenAlpha) : null,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }
    final letters = initials(name);
    final onTile = faded ? colors.onTile.withValues(alpha: _seenAlpha) : colors.onTile;
    return ColoredBox(
      color: faded ? colors.tile.withValues(alpha: _seenAlpha) : colors.tile,
      child: Center(
        child: letters.isEmpty
            ? Icon(Icons.person, size: 26, color: onTile)
            : Text(
                letters,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: onTile),
              ),
      ),
    );
  }
}

class _StoryHouse extends ConsumerWidget {
  const _StoryHouse({required this.author, required this.onTap});

  final StoryAuthor author;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ProcapColors.of(context);
    final level = ref.watch(personLevelProvider(author.authorId)).value;
    return _ShapedStory(
      shape: housePath,
      photo: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: _Face(name: author.name, photoPath: author.photoPath, faded: author.allSeen),
      ),
      // An unwatched story is outlined in the person's level colour; a watched one fades, as on Instagram.
      outline: author.allSeen
          ? colors.onTileMuted.withValues(alpha: 0.5)
          : (level == null ? procapIce : levelColors[level - 1]),
      faded: author.allSeen,
      name: author.name.split(' ').first,
      semanticLabel: AppLocalizations.of(context).storyOf(author.name),
      onTap: onTap,
    );
  }
}

/// Your pin: with no live story, tapping it adds one; otherwise it plays yours, and its + adds another.
class _YourStory extends ConsumerWidget {
  const _YourStory({required this.mine, required this.onWatch});

  final StoryAuthor? mine;
  final VoidCallback? onWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(myProfileProvider).value;
    final mine = this.mine;
    // A little wider than the pin, so the + sits wholly right of the pin's middle and a tap on the photo plays it.
    return SizedBox(
      width: _shapeWidth + 24,
      child: Stack(
        children: [
          _ShapedStory(
            shape: hollowPinPath,
            hollow: true,
            // Always your profile photo, like Instagram; the bright pin says there is a story to watch.
            photo: _Face(name: me?.fullName ?? '', photoPath: me?.photoPath),
            // Brand blue, shading down to its tip: bright with a live story to watch, softer without.
            outline: switch ((mine != null, Theme.of(context).brightness)) {
              (true, Brightness.light) => procapNavyGlow,
              (true, Brightness.dark) => procapIce,
              (false, Brightness.light) => procapCardLabel,
              (false, Brightness.dark) => const Color(0xFF4070D8),
            },
            outlineBottom: switch ((mine != null, Theme.of(context).brightness)) {
              (true, Brightness.light) => procapNavy,
              (true, Brightness.dark) => procapCardLabel,
              (false, Brightness.light) => procapNavyGlow,
              (false, Brightness.dark) => const Color(0xFF2848A8),
            },
            name: l10n.yourStory,
            semanticLabel: mine == null ? l10n.addToStory : l10n.yourStory,
            onTap: onWatch ?? () => addToStory(context, ref),
          ),
          // Its own tap target by the pin's lower right edge, so watching and adding never clash.
          Positioned(
            left: (_shapeWidth + 14) / 2 + 1,
            top: _shapeHeight - 42,
            child: Semantics(
              button: true,
              label: l10n.addToStory,
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => addToStory(context, ref),
                radius: 24,
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: procapIce,
                        shape: BoxShape.circle,
                        border: Border.all(color: Theme.of(context).colorScheme.surfaceContainerHighest, width: 2),
                        boxShadow: const [BoxShadow(color: Color(0x400A1A40), blurRadius: 4, offset: Offset(0, 1))],
                      ),
                      child: const Icon(Icons.add, size: 17, color: procapNavy),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
