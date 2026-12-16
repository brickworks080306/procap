import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/video_picker.dart';

void main() {
  test('a video up to 60 seconds and 25 MB is fine; a second over is allowed for rounding', () {
    checkVideo(length: const Duration(seconds: 60), bytes: maxVideoBytes);
    checkVideo(length: const Duration(seconds: 61), bytes: 1000);
  });

  test('a longer video is refused before it uploads', () {
    expect(() => checkVideo(length: const Duration(seconds: 62), bytes: 1000), throwsA(isA<VideoTooLongException>()));
  });

  test('a video still too large after shrinking is refused', () {
    expect(
      () => checkVideo(length: const Duration(seconds: 30), bytes: maxVideoBytes + 1),
      throwsA(isA<VideoTooBigException>()),
    );
  });
}
