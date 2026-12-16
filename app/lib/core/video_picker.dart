import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_compress/video_compress.dart';
import 'package:video_player/video_player.dart';

import '../l10n/app_localizations.dart';

/// The longest video a tour or story may be. The camera stops recording here; a longer one from the gallery is
/// refused.
const maxVideoLength = Duration(seconds: 60);

/// The most a video may weigh after shrinking: the tours and stories buckets refuse anything larger.
const maxVideoBytes = 25 * 1024 * 1024;

/// A video ready to upload: an MP4 at most 480p, its first frame as a JPEG where the phone can make one, and how long
/// it plays.
class PickedVideo {
  const PickedVideo({required this.bytes, this.poster, required this.length});

  final Uint8List bytes;
  final Uint8List? poster;
  final Duration length;
}

/// The video is longer than [maxVideoLength].
class VideoTooLongException implements Exception {
  const VideoTooLongException();
}

/// The video is larger than [maxVideoBytes] even after shrinking.
class VideoTooBigException implements Exception {
  const VideoTooBigException();
}

/// Refuses a video the server would refuse, before it spends the person's data. A second over is allowed, because
/// phones round a 60-second recording up.
void checkVideo({required Duration length, required int bytes}) {
  if (length > maxVideoLength + const Duration(seconds: 1)) throw const VideoTooLongException();
  if (bytes > maxVideoBytes) throw const VideoTooBigException();
}

/// Records or chooses a video and makes it small enough to upload. Widget tests replace it, because the camera,
/// gallery and video tools cannot run there.
final videoPickerProvider = Provider<VideoPicker>((ref) => const VideoPicker());

class VideoPicker {
  const VideoPicker();

  /// Records (camera) or chooses (gallery) one video, shrunk on the phone to 480p. Null if the person cancels.
  /// Throws [VideoTooLongException] or [VideoTooBigException].
  Future<PickedVideo?> pick(ImageSource source) async {
    final picked = await ImagePicker().pickVideo(source: source, maxDuration: maxVideoLength);
    if (picked == null) return null;
    final video = kIsWeb ? await _asIs(picked) : await _shrunk(picked.path);
    checkVideo(length: video.length, bytes: video.bytes.length);
    return video;
  }

  /// Phones: re-encoded to at most 480 × 640, which also drops where it was filmed, with its first frame as a cover.
  Future<PickedVideo> _shrunk(String path) async {
    final info = await VideoCompress.compressVideo(path, quality: VideoQuality.Res640x480Quality, includeAudio: true);
    final file = info?.file;
    if (info == null || file == null) throw StateError('The video could not be shrunk.');
    final poster = await VideoCompress.getByteThumbnail(path, quality: 70, position: 0);
    return PickedVideo(
      bytes: await file.readAsBytes(),
      poster: poster,
      length: Duration(milliseconds: (info.duration ?? 0).round()),
    );
  }

  /// The web demo: browsers cannot re-encode video, so it goes up as it is, if it is short and small enough.
  Future<PickedVideo> _asIs(XFile picked) async {
    final player = VideoPlayerController.networkUrl(Uri.parse(picked.path));
    try {
      await player.initialize();
      return PickedVideo(bytes: await picked.readAsBytes(), length: player.value.duration);
    } finally {
      await player.dispose();
    }
  }
}

/// Record or choose, as a bottom sheet. Null if the person closes it.
Future<ImageSource?> chooseVideoSource(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.videocam_outlined),
            title: Text(l10n.recordVideo),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.video_library_outlined),
            title: Text(l10n.chooseVideo),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
}

/// What to tell the person when a video cannot be used, or null for any other error.
String? videoProblemMessage(Object error, AppLocalizations l10n) => switch (error) {
  VideoTooLongException() => l10n.videoTooLong,
  VideoTooBigException() => l10n.videoTooBig,
  _ => null,
};
