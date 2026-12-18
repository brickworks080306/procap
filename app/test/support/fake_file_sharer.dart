import 'dart:typed_data';

import 'package:procap/core/file_sharer.dart';

/// Keeps what would go to the share sheet, for tests.
class FakeFileSharer implements FileSharer {
  final List<({Uint8List bytes, String fileName, String mimeType, String? text})> shared = [];

  /// False acts like a computer's browser, which downloads the file instead of opening a share sheet.
  bool hasShareSheet = true;

  @override
  Future<bool> share({required Uint8List bytes, required String fileName, required String mimeType, String? text}) async {
    shared.add((bytes: bytes, fileName: fileName, mimeType: mimeType, text: text));
    return hasShareSheet;
  }

  final List<String> sharedTexts = [];

  @override
  Future<void> shareText(String text) async => sharedTexts.add(text);
}
