import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:procap/core/video_picker.dart';

/// A 30-second video, for tests.
final sampleVideo = PickedVideo(bytes: Uint8List.fromList([0, 0, 0, 24]), length: const Duration(seconds: 30));

/// Hands back [video] (null: the person cancelled) or throws [error], without a camera or gallery; records each source
/// asked for.
class FakeVideoPicker implements VideoPicker {
  FakeVideoPicker({PickedVideo? video, this.error, this.cancel = false}) : video = video ?? sampleVideo;

  final PickedVideo video;
  final bool cancel;

  /// Thrown by the next pick only, so choosing another video can then work.
  Object? error;
  final List<ImageSource> asked = [];

  /// The longest video each pick allowed.
  final List<Duration> maxLengths = [];

  @override
  Future<PickedVideo?> pick(ImageSource source, {Duration maxLength = maxVideoLength, int maxBytes = maxVideoBytes}) async {
    asked.add(source);
    maxLengths.add(maxLength);
    if (error case final failure?) {
      error = null;
      throw failure;
    }
    return cancel ? null : video;
  }
}
