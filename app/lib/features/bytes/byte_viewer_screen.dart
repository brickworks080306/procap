import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/decode_width.dart';
import '../../core/theme/app_theme.dart';
import 'bytes_repository.dart';

/// How long an opened byte stays on screen.
const byteShowTime = Duration(seconds: 6);

/// A byte, full screen and dark like Instagram stories: a bar fills while it shows, then it closes and is gone.
/// Tap anywhere to close it early.
class ByteViewerScreen extends StatefulWidget {
  const ByteViewerScreen({super.key, required this.byte, required this.opened});

  final ByteSummary byte;
  final OpenedByte opened;

  @override
  State<ByteViewerScreen> createState() => _ByteViewerScreenState();
}

class _ByteViewerScreenState extends State<ByteViewerScreen>
    with SingleTickerProviderStateMixin {
  late final _timer = AnimationController(vsync: this, duration: byteShowTime)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) Navigator.pop(context);
    });

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caption = widget.byte.caption;
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          // The whole screen closes it, not only the photo.
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.pop(context),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                widget.opened.photoUrl,
                fit: BoxFit.contain,
                cacheWidth: decodeWidth(context, MediaQuery.sizeOf(context).width),
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  // The time starts once the photo is on screen, not while it downloads.
                  if (frame != null && !_timer.isAnimating && _timer.value == 0) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !_timer.isAnimating) unawaited(_timer.forward());
                    });
                  }
                  return child;
                },
                errorBuilder: (context, error, stack) => const Center(
                  child: Icon(Icons.broken_image_outlined, size: 48),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedBuilder(
                        animation: _timer,
                        builder: (context, _) => LinearProgressIndicator(
                          value: _timer.value,
                          minHeight: 3,
                          borderRadius: BorderRadius.circular(99),
                          color: Colors.white,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                      const SizedBox(height: Spacing.x3),
                      Text(
                        widget.byte.authorName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      if (caption != null) Text(caption, style: Theme.of(context).textTheme.bodyLarge,), ],),),), ],),),),);
  }
}
