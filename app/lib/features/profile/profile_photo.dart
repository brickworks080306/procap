import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/decode_width.dart';
import 'profile_providers.dart';

/// A round profile photo: a newly picked [localPhoto], else the saved [photoPath], else a person icon.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({super.key, this.photoPath, this.localPhoto, this.radius = 48});

  final String? photoPath;
  final Uint8List? localPhoto;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final local = localPhoto;
    final path = photoPath;
    final url = path == null ? null : ref.watch(photoUrlProvider(path)).value;
    final width = decodeWidth(context, radius * 2);
    final ImageProvider? image =
        local != null ? MemoryImage(local) : (url != null ? ResizeImage(NetworkImage(url), width: width) : null);
    return DecoratedBox(
      decoration: ShapeDecoration(shape: CircleBorder(side: BorderSide(color: colorScheme.outline))),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: colorScheme.surface,
        foregroundImage: image,
        child: Icon(Icons.person, size: radius, color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// The design's rounded-square person mark: the photo at [photoPath], else the initials of [name]. [ring] draws an
/// outline around it; [round] makes it a circle, as on your own photo in the top bar.
class PersonSquare extends ConsumerWidget {
  const PersonSquare({super.key, required this.name, this.photoPath, this.size = 40, this.ring, this.round = false, this.opacity = 1});

  final String name;
  final String? photoPath;
  final double size;
  final Color? ring;

  /// A circle instead of a rounded square.
  final bool round;

  /// Below 1 dims the mark (an opened byte), drawn into the image and colours rather than through an Opacity layer.
  final double opacity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final path = photoPath;
    final url = path == null ? null : ref.watch(photoUrlProvider(path)).value;
    final radius = BorderRadius.circular(size * 0.3);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        // Only initials sit on a colour; a photo fills the shape with no edge showing around it.
        color: url == null ? theme.colorScheme.onSurface.withValues(alpha: opacity) : null,
        borderRadius: round ? null : radius,
        shape: round ? BoxShape.circle : BoxShape.rectangle,
        border: ring == null ? null : Border.all(color: ring!, width: size * 0.06),
      ),
      alignment: Alignment.center,
      child: url == null
          ? Text(
              initials(name),
              style: TextStyle(color: theme.colorScheme.surface.withValues(alpha: opacity), fontWeight: FontWeight.w700, fontSize: size * 0.34),
            )
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.5),
              // Decoded at the size shown (avatars are uploaded at 512 px); kept on screen when the signed link renews.
              cacheWidth: decodeWidth(context, size),
              gaplessPlayback: true,
              opacity: opacity < 1 ? AlwaysStoppedAnimation(opacity) : null,
            ),
    );
  }
}

/// Up to two capital letters from a name: "Kabir Mehta" → "KM".
String initials(String name) =>
    name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).take(2).map((part) => part[0].toUpperCase()).join();
