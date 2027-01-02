import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// A video story: plays once from the start, with sound, fitted to the screen. [onReady] gets its length when it can
/// play, so the story's bar fills in step with it; a video that cannot play shows a broken-video icon and reports
/// null, and the story moves on after the usual time.
class StoryVideo extends StatefulWidget {
  const StoryVideo({super.key, required this.url, required this.onReady, required this.paused});

  final String url;
  final void Function(Duration? length) onReady;
  final bool paused;

  @override
  State<StoryVideo> createState() => _StoryVideoState();
}

class _StoryVideoState extends State<StoryVideo> {
  late final _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller.initialize().then(
      (_) {
        if (!mounted) return;
        setState(() {});
        widget.onReady(_controller.value.duration);
        if (!widget.paused) _controller.play();
      },
      onError: (Object _) {
        if (!mounted) return;
        setState(() => _failed = true);
        widget.onReady(null);
      },
    );
  }

  @override
  void didUpdateWidget(StoryVideo old) {
    super.didUpdateWidget(old);
    if (widget.paused == old.paused || !_controller.value.isInitialized) return;
    widget.paused ? _controller.pause() : _controller.play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const Center(child: Icon(Icons.videocam_off_outlined, size: 48));
    if (!_controller.value.isInitialized) return const SizedBox.shrink();
    return Center(
      child: AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller)),
    );
  }
}
