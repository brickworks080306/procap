import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/choice_tiles.dart';
import '../../l10n/app_localizations.dart';
import '../bytes/bytes_row.dart';
import '../tours/add_tour_screen.dart';
import 'feed_repository.dart';

/// What the + in the menu offers, gallery first, like Instagram's create menu: a post from gallery photos or the
/// camera, a video tour, a text post, or a byte.
/// [composerPath] is the composer route under the screen it opens from, so Back returns there.
Future<void> showCreateSheet(BuildContext context, WidgetRef ref, {String composerPath = '/home/new-post'}) async {
  final l10n = AppLocalizations.of(context);
  final choice = await showChoiceSheet<_Create>(
    context,
    title: l10n.create,
    choices: [
      Choice(_Create.gallery, Icons.photo_library_outlined, procapMint, l10n.photoPost, l10n.photoPostHint),
      Choice(_Create.camera, Icons.photo_camera_outlined, procapCoral, l10n.camera, l10n.cameraHint),
      Choice(_Create.tour, Icons.videocam_outlined, procapViolet, l10n.videoTour, l10n.videoTourHint),
      Choice(_Create.text, Icons.edit_outlined, procapIce, l10n.writePost, l10n.writePostHint),
      Choice(_Create.byte, Icons.timelapse_outlined, procapAmber, l10n.dropByte, l10n.dropByteCreateHint),
    ],
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _Create.text:
      await context.push(composerPath);
    case _Create.byte:
      await dropByte(context, ref);
    case _Create.tour:
      await addTour(context, ref);
    case _Create.gallery || _Create.camera:
      final messenger = ScaffoldMessenger.of(context);
      try {
        final source = choice == _Create.gallery ? ImageSource.gallery : ImageSource.camera;
        final photos = await pickPhotos(context, maxDimension: fullPhotoSize, limit: maxPhotosPerPost, source: source);
        if (photos.isNotEmpty && context.mounted) await context.push(composerPath, extra: photos);
      } on UnsupportedPhotoException {
        messenger.showSnackBar(SnackBar(content: Text(l10n.photoNotSupported)));
      }
  }
}

enum _Create { gallery, camera, tour, text, byte }
