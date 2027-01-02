import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/decode_width.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'bytes_repository.dart';

/// How long an opened byte stays on screen.
const byteShowTime = Duration(seconds: 6);

/// Bytes, full screen and dark like Instagram stories: a bar fills while one shows, then it closes and is gone. Tap
/// anywhere for the next unopened byte in the row, and Back to leave. The next byte never opens by itself, because
/// each opens only once.
class ByteViewerScreen extends StatefulWidget {
  const ByteViewerScreen({super.key, required this.bytes, required this.opened, required this.open});

  /// The byte tapped in the row, then the unopened ones after it.
  final List<ByteSummary> bytes;

  /// The first of [bytes], already opened.
  final OpenedByte opened;

  final Future<OpenedByte> Function(String byteId) open;

  @override
  State<ByteViewerScreen> createState() => _ByteViewerScreenState();
}

class _ByteViewerScreenState extends State<ByteViewerScreen>
    with SingleTickerProviderStateMixin {
  late final _timer = AnimationController(vsync: this, duration: byteShowTime)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) Navigator.pop(context);
    });

  int _index = 0;
  late OpenedByte _opened = widget.opened;
  bool _opening = false;

  /// Opens the next byte that is still there; after the last one, closes.
  Future<void> _next() async {
    if (_opening) return;
    _opening = true;
    _timer.stop();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    for (var index = _index + 1; index < widget.bytes.length; index++) {
      try {
        final opened = await widget.open(widget.bytes[index].id);
        if (!mounted) return;
        setState(() {
          _index = index;
          _opened = opened;
          _opening = false;
        });
        _timer.reset();
        return;
      } on ByteGoneException {
        // Expired or taken back since the row loaded: on to the one after it.
        if (!mounted) return;
      } catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
        break;
      }
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final byte = widget.bytes[_index];
    final caption = byte.caption;
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          // The whole screen, not only the photo.
          behavior: HitTestBehavior.opaque,
          onTap: _next,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                _opened.photoUrl,
                key: ValueKey(byte.id),
                fit: BoxFit.contain,
                cacheWidth: decodeWidth(context, MediaQuery.sizeOf(context).width),
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  // The time starts once the photo is on screen, not while it downloads.
                  if (frame != null && !_opening && !_timer.isAnimating && _timer.value == 0) {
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
                      const SizedBox(height: Spacing.x1),
                      Row(
                        spacing: Spacing.x2,
                        children: [
                          TextButton.icon(
                            style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(48, 48)),
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back),
                            label: Text(MaterialLocalizations.of(context).backButtonTooltip),
                          ),
                          Expanded(
                            child: Text(
                              byte.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: darkTheme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      if (caption != null) Text(caption, style: darkTheme.textTheme.bodyLarge), ],),),), ],),),),);
  }
}
