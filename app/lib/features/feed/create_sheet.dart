import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/photo_picker.dart';
import '../../l10n/app_localizations.dart';
import '../bytes/bytes_row.dart';
import '../tours/add_tour_screen.dart';
import 'feed_repository.dart';

/// What the + in the menu offers, gallery first, like Instagram's create menu: a post from gallery photos or the
/// camera, a video tour, a text post, or a byte.
/// [composerPath] is the composer route under the screen it opens from, so Back returns there.
Future<void> showCreateSheet(BuildContext context, WidgetRef ref, {String composerPath = '/home/new-post'}) async {
  final l10n = AppLocalizations.of(context);
  final choice = await showModalBottomSheet<_Create>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (choice, icon, label) in [
            (_Create.gallery, Icons.photo_library_outlined, l10n.choosePhoto),
            (_Create.camera, Icons.photo_camera_outlined, l10n.takePhoto),
            (_Create.tour, Icons.videocam_outlined, l10n.videoTour),
            (_Create.text, Icons.edit_outlined, l10n.writePost),
            (_Create.byte, Icons.timelapse_outlined, l10n.dropByte),
          ])
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, choice)),
        ],
      ),
    ),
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
