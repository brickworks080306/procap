import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/photo_compress.dart';
import '../../core/random_uuid.dart';

/// The funky frames a byte can show in (the same list as the database).
enum ByteShape { blob, star, arch, ticket, burst }

/// One byte in the Bytes row: who dropped it, its frame, and whether the reader has already opened it.
class ByteSummary {
  const ByteSummary({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorPhotoPath,
    required this.shape,
    this.caption,
    required this.createdAt,
    required this.opened,
  });

  factory ByteSummary.fromRow(Map<String, dynamic> row) => ByteSummary(
    id: row['byte_id'] as String,
    authorId: row['author_id'] as String,
    authorName: row['author_name'] as String,
    authorPhotoPath: row['author_photo_path'] as String?,
    shape: ByteShape.values.asNameMap()[row['shape']] ?? ByteShape.blob,
    caption: row['caption'] as String?,
    createdAt: DateTime.parse(row['created_at'] as String),
    opened: row['opened'] as bool,
  );

  final String id;
  final String authorId;
  final String authorName;
  final String? authorPhotoPath;
  final ByteShape shape;
  final String? caption;
  final DateTime createdAt;
  final bool opened;
}

/// A byte the server let the reader open: its photo's short-lived link.
class OpenedByte {
  const OpenedByte({required this.photoUrl});

  final String photoUrl;
}

/// The server refused to open a byte: already opened once, expired, or no longer shown to this person.
class ByteGoneException implements Exception {
  const ByteGoneException();
}

final bytesRepositoryProvider = Provider<BytesRepository>(
  (ref) => BytesRepository(Supabase.instance.client),
);

/// One of the reader's own bytes, live or expired, with a short-lived link to its photo (Your bytes).
class MyByte {
  const MyByte({required this.id, required this.shape, required this.createdAt, required this.expiresAt, required this.photoUrl, this.caption});

  final String id;
  final ByteShape shape;
  final String? caption;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String photoUrl;

  bool get live => expiresAt.isAfter(DateTime.now());
}

/// How many of your own bytes Your bytes loads at a time.
const myBytesPageSize = 60;

/// Drops and opens bytes. One-time viewing is enforced by the database (open_byte) and the private bucket's rules.
class BytesRepository {
  BytesRepository(this._client);

  final SupabaseClient _client;

  /// Live bytes of people the reader follows, newest first (at most 50).
  Future<List<ByteSummary>> fetchRow() async {
    final rows = await _client.rpc<List<dynamic>>('bytes_row');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        ByteSummary.fromRow(row),
    ];
  }

  /// Opens a byte once. Throws [ByteGoneException] if the server refuses.
  Future<OpenedByte> open(String byteId) async {
    final String path;
    try {
      path = await _client.rpc<String>(
        'open_byte',
        params: {'target_byte': byteId},
      );
    } on PostgrestException catch (error) {
      if (error.message == 'byte_already_opened' || error.message == 'byte_not_found') {
        throw const ByteGoneException();
      }
      rethrow;
    }
    // The bucket lets a viewer fetch the photo only for five minutes after opening; one minute is plenty to show it.
    return OpenedByte(
      photoUrl: await _client.storage.from('bytes').createSignedUrl(path, 60),
    );
  }

  /// The reader's own bytes, live and expired, newest first: [myBytesPageSize] at a time, older than [before] when
  /// given. Only the author can read their expired bytes; the database hides them from everyone else.
  Future<List<MyByte>> myBytes(String userId, {DateTime? before}) async {
    var query = _client
        .from('bytes')
        .select('id, media_path, shape, caption, created_at, expires_at')
        .eq('author_id', userId);
    if (before != null) query = query.lt('created_at', before.toUtc().toIso8601String());
    final rows = await query.order('created_at', ascending: false).limit(myBytesPageSize);
    if (rows.isEmpty) return const [];
    // Authors may always fetch their own photos; ten minutes is enough to look through them.
    final links = await _client.storage
        .from('bytes')
        .createSignedUrlsResult([for (final row in rows) row['media_path'] as String], 600);
    final urlByPath = {for (final link in links.whereType<SignedUrlSuccess>()) link.path: link.signedUrl};
    return [
      for (final row in rows)
        MyByte(
          id: row['id'] as String,
          shape: ByteShape.values.byName(row['shape'] as String),
          caption: row['caption'] as String?,
          createdAt: DateTime.parse(row['created_at'] as String),
          expiresAt: DateTime.parse(row['expires_at'] as String),
          photoUrl: urlByPath[row['media_path']] ?? '',
        ),
    ];
  }

  /// Uploads [photo] into the person's folder (re-encoded, which also removes where it was taken), then saves the byte.
  Future<void> drop({
    required String userId,
    required Uint8List photo,
    required ByteShape shape,
    String? caption,
  }) async {
    final id = randomUuid();
    final path = '$userId/$id.jpg';
    final compressed = await compressPhoto(photo, maxSide: 1280, quality: 75);
    await _client.storage
        .from('bytes')
        .uploadBinary(
          path,
          compressed.bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    await _client.from('bytes').insert({
      'id': id,
      'media_path': path,
      'shape': shape.name,
      'caption': caption,
    });
  }
}
