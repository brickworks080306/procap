import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../l10n/app_localizations.dart';

/// The video player for one tour. Widget tests replace it with a plain box, because the native player cannot run there.
final tourVideoProvider = Provider<Widget Function(String url)>(
  (ref) =>
      (url) => TourVideo(url: url),
);

/// One tour's video, filling the screen like a reel and looping. It plays only while it is mostly on screen, so a
/// tour swiped away, a hidden tab or a screen opened on top goes quiet; a tap pauses it and taps again to play.
class TourVideo extends StatefulWidget {
  const TourVideo({super.key, required this.url});

  final String url;

  @override
  State<TourVideo> createState() => _TourVideoState();
}

class _TourVideoState extends State<TourVideo> {
  // Made only while the tour is on screen, so a swiped-away tour or a hidden tab holds no native player.
  VideoPlayerController? _controller;
  bool _onScreen = false;
  bool _pausedByTap = false;

  void _onVisibilityChanged(VisibilityInfo info) {
    if (!mounted) return;
    _onScreen = info.visibleFraction > 0.6;
    if (info.visibleFraction == 0) {
      _release();
      return;
    }
    if (_controller == null) _start();
    _playOrPause();
  }

  void _start() {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    controller.addListener(_showError);
    controller.initialize().then((_) {
      if (!mounted || _controller != controller) return;
      controller.setLooping(true);
      _playOrPause();
      setState(() {});
    }, onError: (Object _) {}); // the failure also lands in value.hasError, which _showError reacts to
  }

  void _showError() {
    if (mounted && (_controller?.value.hasError ?? false)) setState(() {});
  }

  void _release() {
    final controller = _controller;
    if (controller == null) return;
    controller.removeListener(_showError);
    setState(() => _controller = null);
    // The VideoPlayer still holds it until the next frame takes it off screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  void _playOrPause() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    _onScreen && !_pausedByTap ? controller.play() : controller.pause();
  }

  @override
  void dispose() {
    _controller?.removeListener(_showError);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller;
    return VisibilityDetector(
      key: ValueKey(widget.url),
      onVisibilityChanged: _onVisibilityChanged,
      child: Semantics(
        button: true,
        label: _pausedByTap ? l10n.tourPlay : l10n.tourPause,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            _pausedByTap = !_pausedByTap;
            _playOrPause();
          }),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (controller?.value.hasError ?? false)
                Center(
                  child: Text(
                    l10n.tourVideoError,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                )
              else if (controller != null && controller.value.isInitialized)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: controller.value.size.width,
                    height: controller.value.size.height,
                    child: VideoPlayer(controller),
                  ),
                ),
              if (_pausedByTap) const Center(child: Icon(Icons.play_arrow_rounded, size: 80, color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}
