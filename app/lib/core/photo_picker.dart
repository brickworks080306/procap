import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import 'theme/app_theme.dart';
import 'widgets/choice_tiles.dart';

/// Lets the person take or choose a photo, resized to at most [maxDimension] pixels on its longer side.
/// With a [source], goes straight there instead of asking camera or gallery.
/// Returns null if they cancel. Throws [UnsupportedPhotoException] if it is not JPEG, PNG or WebP.
Future<Uint8List?> pickPhoto(BuildContext context, {required double maxDimension, int quality = 80, ImageSource? source}) async {
  source ??= await _choosePhotoSource(context);
  if (source == null) return null;
  final picked = await ImagePicker().pickImage(
    source: source,
    maxWidth: maxDimension,
    maxHeight: maxDimension,
    imageQuality: quality,
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  if (photoContentType(bytes) == null) throw const UnsupportedPhotoException();
  return bytes;
}

/// Lets the person take one photo, or choose up to [limit] from the gallery, each resized like [pickPhoto].
/// Returns an empty list if they cancel. Throws [UnsupportedPhotoException] if any is not JPEG, PNG or WebP.
Future<List<Uint8List>> pickPhotos(
  BuildContext context, {
  required double maxDimension,
  required int limit,
  int quality = 80,
  ImageSource? source,
}) async {
  source ??= await _choosePhotoSource(context);
  if (source == null) return [];
  final picker = ImagePicker();
  final picked = source == ImageSource.camera
      ? [?await picker.pickImage(source: source, maxWidth: maxDimension, maxHeight: maxDimension, imageQuality: quality)]
      : await picker.pickMultiImage(maxWidth: maxDimension, maxHeight: maxDimension, imageQuality: quality, limit: limit);
  // Some phones ignore the limit, so it is applied here as well.
  final photos = [for (final file in picked.take(limit)) await file.readAsBytes()];
  if (photos.any((photo) => photoContentType(photo) == null)) throw const UnsupportedPhotoException();
  return photos;
}

/// Camera or gallery, as a bottom sheet. Null if the person closes it.
Future<ImageSource?> _choosePhotoSource(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showChoiceSheet<ImageSource>(
    context,
    title: l10n.addPhotoTitle,
    choices: [
      Choice(ImageSource.camera, Icons.photo_camera_outlined, procapCoral, l10n.takePhoto, l10n.takePhotoHint),
      Choice(ImageSource.gallery, Icons.photo_library_outlined, procapMint, l10n.choosePhoto, l10n.photoPostHint),
    ],
  );
}

class UnsupportedPhotoException implements Exception {
  const UnsupportedPhotoException();
}

/// The image type from the file's first bytes, or null if it is not JPEG, PNG or WebP.
String? photoContentType(Uint8List bytes) {
  bool startsWith(List<int> prefix, [int offset = 0]) =>
      bytes.length >= offset + prefix.length &&
      Iterable<int>.generate(prefix.length).every((i) => bytes[offset + i] == prefix[i]);

  if (startsWith([0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (startsWith([0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (startsWith([0x52, 0x49, 0x46, 0x46]) && startsWith([0x57, 0x45, 0x42, 0x50], 8)) return 'image/webp';
  return null;
}
