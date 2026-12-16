import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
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
    isScrollControlled: true,
    builder: (context) => const _CreateMenu(),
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

/// Four big tiles and one wide one, each with its own colour and a one-line hint, so people who have never tried an
/// option can tell what it does.
class _CreateMenu extends StatelessWidget {
  const _CreateMenu();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    Widget tile(_Create choice, IconData icon, Color colour, String label, String hint, {bool wide = false}) =>
        _CreateTile(
      wide: wide,
      icon: icon,
      colour: colour,
      label: label,
      hint: hint,
      onTap: () => Navigator.pop(context, choice),
    );
    Widget pair(Widget left, Widget right) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Expanded(child: left), const SizedBox(width: Spacing.x3), Expanded(child: right)],
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.create, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: Spacing.x3),
            pair(
              tile(_Create.gallery, Icons.photo_library_outlined, procapMint, l10n.photoPost, l10n.photoPostHint),
              tile(_Create.camera, Icons.photo_camera_outlined, procapCoral, l10n.camera, l10n.cameraHint),
            ),
            const SizedBox(height: Spacing.x3),
            pair(
              tile(_Create.tour, Icons.videocam_outlined, procapViolet, l10n.videoTour, l10n.videoTourHint),
              tile(_Create.text, Icons.edit_outlined, procapIce, l10n.writePost, l10n.writePostHint),
            ),
            const SizedBox(height: Spacing.x3),
            tile(_Create.byte, Icons.timelapse_outlined, procapAmber, l10n.dropByte, l10n.dropByteCreateHint, wide: true),
          ],
        ),
      ),
    );
  }
}

class _CreateTile extends StatelessWidget {
  const _CreateTile({
    required this.icon,
    required this.colour,
    required this.label,
    required this.hint,
    required this.onTap,
    this.wide = false,
  });

  /// The full-width tile: icon, words and a chevron in one row.
  final bool wide;

  final IconData icon;
  final Color colour;
  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(Radii.card);
    final badge = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(16)),
      child: Icon(icon, color: procapNavy),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: Spacing.x1),
        Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
    return Semantics(
      button: true,
      label: '$label. $hint',
      excludeSemantics: true,
      child: Material(
        color: colour.withValues(alpha: dark ? 0.15 : 0.18),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.x4),
              child: wide
                  ? Row(
                      children: [
                        badge,
                        const SizedBox(width: Spacing.x4),
                        Expanded(child: words),
                        Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [badge, const SizedBox(height: Spacing.x3), words],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
