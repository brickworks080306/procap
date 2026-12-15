import 'package:flutter/material.dart';

import '../../core/decode_width.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'post.dart';

/// A post's photos in the feed, laid out like Facebook: one photo in its own shape; otherwise rows of two
/// (three photos: one wide on top, two below), at most four shown, with "+N" on the fourth when there are more.
/// Tapping a photo opens [PhotoViewerScreen] at that photo.
class PostPhotoGrid extends StatelessWidget {
  const PostPhotoGrid({super.key, required this.photos});

  final List<PostPhoto> photos;

  @override
  Widget build(BuildContext context) {
    if (photos.length == 1) {
      final photo = photos.single;
      // Very tall or very wide photos are cropped to keep the feed readable.
      return AspectRatio(aspectRatio: (photo.width / photo.height).clamp(0.8, 1.91), child: _tile(context, 0));
    }
    final topRow = photos.length == 3 ? [0] : [0, 1];
    final bottomRow = switch (photos.length) { 2 => <int>[], 3 => [1, 2], _ => [2, 3] };
    return Column(
      children: [
        _row(context, topRow),
        if (bottomRow.isNotEmpty) ...[const SizedBox(height: Spacing.x1), _row(context, bottomRow)],
      ],
    );
  }

  Widget _row(BuildContext context, List<int> indexes) => AspectRatio(
        aspectRatio: 2,
        child: Row(
          children: [
            for (final index in indexes) ...[
              if (index != indexes.first) const SizedBox(width: Spacing.x1),
              Expanded(child: _tile(context, index)),
            ],
          ],
        ),
      );

  Widget _tile(BuildContext context, int index) {
    final l10n = AppLocalizations.of(context);
    final hiddenCount = photos.length - 4;
    final showsMore = index == 3 && hiddenCount > 0;
    return Semantics(
      button: true,
      label: l10n.photoOfCount(index + 1, photos.length),
      child: GestureDetector(
        onTap: () => Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (context) => PhotoViewerScreen(photos: photos, initialIndex: index),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _NetworkPhoto(url: photos[index].previewUrl, fit: BoxFit.cover),
            if (showsMore)
              ColoredBox(
                color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.6),
                child: Center(
                  child: Text(
                    '+$hiddenCount',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: darkTheme.colorScheme.onSurface),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen photos, dark in both modes like WhatsApp: swipe between them, pinch to zoom.
/// The preview shows at once (it is already loaded) and the full photo replaces it when it arrives.
class PhotoViewerScreen extends StatefulWidget {
  const PhotoViewerScreen({super.key, required this.photos, required this.initialIndex});

  final List<PostPhoto> photos;
  final int initialIndex;

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final _pageController = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Theme(
      data: darkTheme,
      child: Scaffold(
        appBar: AppBar(
          title: widget.photos.length > 1 ? Text(l10n.photoOfCount(_index + 1, widget.photos.length)) : null,
        ),
        body: PageView.builder(
          controller: _pageController,
          itemCount: widget.photos.length,
          onPageChanged: (index) => setState(() => _index = index),
          itemBuilder: (context, index) {
            final photo = widget.photos[index];
            return InteractiveViewer(maxScale: 4, child: FullScreenPhoto(photo: photo, forZoom: true));
          },
        ),
      ),
    );
  }
}

/// One photo filling the screen: the preview at once (the feed already loaded it), then the full photo over it.
class FullScreenPhoto extends StatelessWidget {
  const FullScreenPhoto({super.key, required this.photo, this.forZoom = false});

  final PostPhoto photo;

  /// Keeps the full photo at its own size so pinch-zoom stays sharp; otherwise it is decoded at screen size.
  final bool forZoom;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          _NetworkPhoto(url: photo.previewUrl, fit: BoxFit.contain),
          Image.network(
            photo.fullUrl,
            fit: BoxFit.contain,
            cacheWidth: forZoom ? null : decodeWidth(context, MediaQuery.sizeOf(context).width),
            errorBuilder: (context, error, stack) => const SizedBox.shrink(),
          ),
        ],
      );
}

/// A photo from a link: a plain block while it loads, a broken-photo icon if it cannot load.
class _NetworkPhoto extends StatelessWidget {
  const _NetworkPhoto({required this.url, required this.fit});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Image.network(
      url,
      fit: fit,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          frame == null && !wasSynchronouslyLoaded ? ColoredBox(color: colorScheme.outlineVariant) : child,
      errorBuilder: (context, error, stack) => ColoredBox(
        color: colorScheme.outlineVariant,
        child: Center(child: Icon(Icons.broken_image_outlined, color: colorScheme.onSurfaceVariant)),
      ),
    );
  }
}
