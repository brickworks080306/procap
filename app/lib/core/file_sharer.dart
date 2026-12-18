import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

final fileSharerProvider = Provider<FileSharer>((ref) => FileSharer());

/// Hands a file to the phone's share sheet (WhatsApp, Instagram, Files, email…), with an optional message.
class FileSharer {
  /// Returns false when there was no share sheet (a computer's browser): the file was downloaded instead and the
  /// message went nowhere, so the caller can offer the link another way.
  Future<bool> share({required Uint8List bytes, required String fileName, required String mimeType, String? text}) async {
    // An in-memory file works on phones and in browsers alike; a browser has no folder to write to.
    final file = XFile.fromData(bytes, name: fileName, mimeType: mimeType);
    final result = await SharePlus.instance.share(ShareParams(files: [file], fileNameOverrides: [fileName], text: text));
    return result.status != ShareResultStatus.unavailable;
  }

  /// Hands just a message to the share sheet, such as a post with an invite link.
  Future<void> shareText(String text) => SharePlus.instance.share(ShareParams(text: text));
}
