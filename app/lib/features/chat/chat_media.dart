import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/decode_width.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../feed/post.dart';
import '../feed/post_photos.dart';
import 'chat_composer.dart';
import 'chat_message.dart';
import 'chat_repository.dart';

/// A short-lived link to a chat photo or voice note, shared by every bubble that shows it. Links last an hour; each is
/// kept for 50 minutes, so scrolling back or reopening the chat reuses it (and the downloaded image) instead of signing
/// a new link, whose new token would download the photo again.
final chatMediaUrlProvider = FutureProvider.autoDispose.family<String, String>((ref, path) async {
  final url = await ref.watch(chatRepositoryProvider).mediaUrl(path);
  if (!ref.mounted) return url; // The bubble scrolled away while signing: nothing to keep.
  final keep = ref.keepAlive();
  final expiry = Timer(const Duration(minutes: 50), keep.close);
  ref.onDispose(expiry.cancel);
  return url;
});

const _maxPhotoWidth = 240.0;
const _maxPhotoHeight = 320.0;

/// A photo in a chat bubble, at its own shape; tap to see it full screen. The reader's own photo shows from the phone
/// while it uploads.
class ChatPhoto extends ConsumerWidget {
  const ChatPhoto({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = (message.mediaWidth ?? 1).toDouble();
    final height = (message.mediaHeight ?? 1).toDouble();
    final boxRatio = (width / height).clamp(0.6, 1.8);
    final boxWidth = boxRatio * _maxPhotoHeight < _maxPhotoWidth ? boxRatio * _maxPhotoHeight : _maxPhotoWidth;
    // Covering the box, a photo wider than the box is drawn wider than it.
    final drawnWidth = width / height > boxRatio ? boxWidth / boxRatio * width / height : boxWidth;
    final local = message.localMedia;
    final path = message.mediaPath;
    final url = local == null && path != null ? ref.watch(chatMediaUrlProvider(path)).value : null;
    final placeholder = ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest);
    return Semantics(
      image: true,
      label: AppLocalizations.of(context).chatPhoto,
      child: GestureDetector(
        onTap: url == null
            ? null
            : () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (context) => PhotoViewerScreen(
                    photos: [PostPhoto(previewUrl: url, fullUrl: url, width: message.mediaWidth ?? 1, height: message.mediaHeight ?? 1)],
                    initialIndex: 0,
                  ),
                )),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.container),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxPhotoWidth, maxHeight: _maxPhotoHeight),
            child: AspectRatio(
              aspectRatio: boxRatio,
              child: local != null
                  ? Image.memory(local, fit: BoxFit.cover)
                  : url == null
                      ? placeholder
                      : Image.network(
                          url,
                          fit: BoxFit.cover,
                          cacheWidth: decodeWidth(context, drawnWidth),
                          errorBuilder: (context, error, stack) => placeholder,
                        ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A voice note: play or pause, how far it has played, and its length, like WhatsApp.
class VoiceNotePlayer extends ConsumerStatefulWidget {
  const VoiceNotePlayer({super.key, required this.message, required this.color});

  final ChatMessage message;
  final Color color;

  @override
  ConsumerState<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends ConsumerState<VoiceNotePlayer> {
  /// Made on the first tap, so a chat full of voice notes does not load them all.
  AudioPlayer? _player;

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  bool _loading = false;

  Future<void> _playOrPause() async {
    final path = widget.message.mediaPath;
    if (path == null || _loading) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final player = _player ??= AudioPlayer();
    setState(() {});
    if (player.playing) return player.pause();
    try {
      if (player.audioSource == null) {
        _loading = true;
        await player.setUrl(await ref.read(chatMediaUrlProvider(path).future));
      }
      if (player.processingState == ProcessingState.completed) await player.seek(Duration.zero);
      await player.play();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final length = Duration(milliseconds: widget.message.mediaDurationMs ?? 0);
    final player = _player;
    // Not playable until it reaches the server.
    final ready = widget.message.status == MessageStatus.sent;
    return StreamBuilder<PlayerState>(
      stream: player?.playerStateStream,
      builder: (context, playerState) {
        final playing = playerState.data?.playing == true && playerState.data?.processingState != ProcessingState.completed;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: playing ? l10n.pause : l10n.play,
              onPressed: ready ? _playOrPause : null,
              icon: Icon(playing ? Icons.pause : Icons.play_arrow, color: widget.color),
            ),
            SizedBox(
              width: 120,
              child: StreamBuilder<Duration>(
                stream: player?.positionStream,
                builder: (context, position) => LinearProgressIndicator(
                  value: length.inMilliseconds == 0 ? 0 : ((position.data ?? Duration.zero).inMilliseconds / length.inMilliseconds).clamp(0, 1),
                  color: widget.color,
                  backgroundColor: widget.color.withValues(alpha: 0.25),
                ),
              ),
            ),
            const SizedBox(width: Spacing.x2),
            Text(voiceNoteClock(length), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: widget.color)),
          ],
        );
      },
    );
  }
}
