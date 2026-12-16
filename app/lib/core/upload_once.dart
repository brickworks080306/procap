import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Uploads [bytes] to [path] in [bucket]. Uploading it again (a retry after the upload got through but the save after
/// it failed) is not an error: storage answers 409, "already there".
Future<void> uploadOnce(StorageFileApi bucket, String path, Uint8List bytes, String contentType) async {
  try {
    await bucket.uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType));
  } on StorageException catch (error) {
    if (error.statusCode != '409') rethrow;
  }
}
