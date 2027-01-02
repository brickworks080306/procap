import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/choice_tiles.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/profile_photo.dart';
import '../profile/profile_providers.dart';
import 'byte_frame.dart';
import 'byte_viewer_screen.dart';
import 'my_bytes_screen.dart';
import 'bytes_repository.dart';

export 'byte_frame.dart';

final bytesRowProvider = FutureProvider.autoDispose<List<ByteSummary>>(
  (ref) => ref.watch(bytesRepositoryProvider).fetchRow(),
);

/// The Bytes cards at the top of Messages: the tall "Drop a byte" card, then a card with "Your bytes"
/// (if you have any live) and live bytes from people the reader follows. Unopened bytes glow; opened ones fade,
/// because a byte opens only once.
class BytesRow extends ConsumerWidget {
  const BytesRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = ProcapColors.of(context);
    final bytes = ref.watch(bytesRowProvider).value ?? const [];
    final fresh = bytes.where((byte) => !byte.opened).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x3),
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Spacing.x3 - 1,
          children: [
            const SizedBox(width: 112, child: _DropByteButton()),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.tile,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [Color.alphaBlend(Colors.white.withValues(alpha: theme.brightness == Brightness.light ? 0.45 : 0.06), colors.tile), colors.tile],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(26),
                    topRight: Radius.circular(60),
                    bottomLeft: Radius.circular(26),
                    bottomRight: Radius.circular(26),
                  ),
                  border: Border.all(color: Colors.white.withValues(alpha: theme.brightness == Brightness.light ? 0.4 : 0.08)),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: Spacing.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x6, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.bytes,
                                style: theme.textTheme.titleMedium?.copyWith(color: colors.onTile, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                              ),
                            ),
                            if (fresh > 0)
                              DecoratedBox(
                                decoration: ShapeDecoration(color: Colors.white.withValues(alpha: theme.brightness == Brightness.light ? 0.65 : 0.12), shape: const StadiumBorder()),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: Spacing.x2, vertical: 2),
                                  child: Text(
                                    l10n.bytesNew(fresh),
                                    style: TextStyle(fontFamily: procapMono, fontSize: 11, fontWeight: FontWeight.w500, color: colors.onTile),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x2, 0),
                          children: [
                            const MyBytesButton(),
                            if (bytes.isEmpty)
                              Center(
                                child: SizedBox(
                                  width: 160,
                                  child: Text(l10n.bytesEmpty, style: theme.textTheme.bodySmall?.copyWith(color: colors.onTileMuted)),
                                ),
                              ),
                            for (final (index, byte) in bytes.indexed)
                              _ByteBubble(byte: byte, after: bytes.skip(index + 1)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How big a byte's ring is in the row.
const byteBubbleSize = 62.0;

/// A byte's frame with a spinning-looking ring: light indigo through blue to navy, or grey once opened.
class ByteRing extends StatelessWidget {
  const ByteRing({super.key, required this.shape, required this.child, this.opened = false, this.size = byteBubbleSize});

  final ByteShape shape;
  final Widget child;
  final bool opened;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = ProcapColors.of(context);
    final frame = byteFrame(shape);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.065),
      decoration: ShapeDecoration(
        shape: frame,
        color: opened ? Theme.of(context).colorScheme.outlineVariant : null,
        gradient: opened ? null : SweepGradient(colors: [procapIce, const Color(0xFF4070D8), colors.pin, procapIce]),
      ),
      child: ClipPath(clipper: ShapeBorderClipper(shape: frame), child: child),
    );
  }
}

class _ByteBubble extends ConsumerWidget {
  const _ByteBubble({required this.byte, required this.after});

  final ByteSummary byte;

  /// The bytes to its right in the row.
  final Iterable<ByteSummary> after;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      final repository = ref.read(bytesRepositoryProvider);
      final opened = await repository.open(byte.id);
      await navigator.push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (context) => ByteViewerScreen(
            bytes: [byte, ...after.where((next) => !next.opened)],
            opened: opened,
            open: repository.open,
          ),
        ),
      );
    } on ByteGoneException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.byteGone)));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(friendlyErrorMessage(error, l10n))),
      );
    }
    ref.invalidate(bytesRowProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = ProcapColors.of(context);
    return Semantics(
      button: true,
      label: byte.opened ? '${byte.authorName}, ${l10n.byteOpened}' : byte.authorName,
      excludeSemantics: true,
      child: InkWell(
        onTap: byte.opened ? null : () => _open(context, ref),
        customBorder: byteFrame(byte.shape),
        child: Padding(
          padding: const EdgeInsets.only(right: Spacing.x3),
          child: Column(
            children: [
              // Dimmed directly, not through an Opacity layer (an offscreen pass per byte on every frame).
              ByteRing(
                shape: byte.shape,
                opened: byte.opened,
                child: PersonSquare(
                  name: byte.authorName,
                  photoPath: byte.authorPhotoPath,
                  size: byteBubbleSize,
                  opacity: byte.opened ? 0.5 : 1,
                ),
              ),
              const SizedBox(height: Spacing.x1 + 2),
              SizedBox(
                width: byteBubbleSize + 8,
                child: Text(
                  byte.opened ? l10n.byteOpened : byte.authorName.split(' ').first,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: byte.opened ? FontWeight.w500 : FontWeight.w600,
                    color: byte.opened ? colors.onTileMuted : colors.onTile,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Most photos dropped as bytes in one go from the gallery.
const maxBytesAtOnce = 10;

/// Drops bytes: take a photo, or upload up to [maxBytesAtOnce] from the gallery (straight there with [source]), pick
/// one frame for them all, and send them. Says how it went in a snack bar. [onUploading] hears when the upload starts
/// (true) and ends (false). Used by your spot in the Bytes row and by the + menu.
Future<void> dropByte(BuildContext context, WidgetRef ref, {ImageSource? source, ValueChanged<bool>? onUploading}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  var dropped = 0;
  try {
    final photos = await pickPhotos(context, maxDimension: 1600, limit: maxBytesAtOnce, source: source);
    if (photos.isEmpty || !context.mounted) return;
    final shape = await showAppSheet<ByteShape>(context: context, showDragHandle: true, builder: (context) => _ShapePicker());
    if (shape == null) return;
    final repository = ref.read(bytesRepositoryProvider);
    final userId = ref.read(authServiceProvider).currentUserId!;
    onUploading?.call(true);
    try {
      // One at a time, so the daily limit stops the rest cleanly and the ones before it stay dropped.
      for (final photo in photos) {
        await repository.drop(userId: userId, photo: photo, shape: shape);
        dropped++;
      }
    } finally {
      onUploading?.call(false);
    }
    messenger.showSnackBar(SnackBar(content: Text(dropped == 1 ? l10n.byteDropped : l10n.bytesDropped(dropped))));
  } on UnsupportedPhotoException {
    messenger.showSnackBar(SnackBar(content: Text(l10n.photoNotSupported)));
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
  } finally {
    if (dropped > 0) ref.invalidate(myBytesProvider);
  }
}

/// Your own spot in the row: take or choose a photo, pick a frame, and drop it.
class _DropByteButton extends ConsumerStatefulWidget {
  const _DropByteButton();

  @override
  ConsumerState<_DropByteButton> createState() => _DropByteButtonState();
}

class _DropByteButtonState extends ConsumerState<_DropByteButton> {
  bool _dropping = false;

  Future<void> _drop() => dropByte(context, ref, onUploading: (busy) {
        if (mounted) setState(() => _dropping = busy);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ProcapColors.of(context);
    final me = ref.watch(myProfileProvider).value;
    const shape = BorderRadius.only(
      topLeft: Radius.circular(26),
      topRight: Radius.circular(26),
      bottomRight: Radius.circular(26),
      bottomLeft: Radius.circular(60),
    );
    return Semantics(
      button: true,
      label: '${l10n.dropByte}. ${l10n.dropByteHint}',
      excludeSemantics: true,
      child: Material(
        color: colors.pin,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _dropping ? null : _drop,
          child: Stack(
            children: [
              // The design's two soft circles behind the photo.
              Positioned(left: -14, top: -12, child: _Circle(diameter: 60, color: const Color(0xFF7AA0EC).withValues(alpha: 0.9))),
              const Positioned(right: -60, bottom: -36, child: _Circle(diameter: 120, color: Color(0xFF4070D8))),
              Positioned(right: 18, top: 16, child: _Circle(diameter: 6, color: colors.onPin)),
              Positioned(right: 32, top: 32, child: _Circle(diameter: 4, color: colors.onPin)),
              Positioned(
                left: 14,
                top: 14,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: blobRadius(const Size(56, 56)),
                    boxShadow: [BoxShadow(color: colors.onPin, spreadRadius: 3), const BoxShadow(color: procapIce, spreadRadius: 5)],
                  ),
                  child: ClipRRect(
                    borderRadius: blobRadius(const Size(56, 56)),
                    child: PersonSquare(name: me?.fullName ?? '', photoPath: me?.photoPath, size: 56),
                  ),
                ),
              ),
              Positioned(
                left: 52,
                top: 50,
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(color: colors.onPin, shape: const StarBorder(points: 9, innerRadiusRatio: 0.72)),
                  child: _dropping
                      ? SizedBox.square(dimension: 11, child: CircularProgressIndicator(strokeWidth: 2, color: colors.pin))
                      : Icon(Icons.add, size: 17, weight: 800, color: colors.pin),
                ),
              ),
              Positioned(
                left: -8,
                right: -8,
                top: 78,
                child: CustomPaint(size: const Size.fromHeight(12), painter: _Squiggle(color: colors.onPin.withValues(alpha: 0.55))),
              ),
              Positioned(
                left: 14,
                right: 10,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.dropByte,
                      style: TextStyle(color: colors.onPin, fontSize: 14, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.2),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.dropByteHint,
                      style: TextStyle(fontFamily: procapMono, fontSize: 10, height: 1.35, color: colors.onPin.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      SizedBox.square(dimension: diameter, child: DecoratedBox(decoration: BoxDecoration(color: color, shape: BoxShape.circle)));
}

/// The wavy line across the Drop a byte card.
class _Squiggle extends CustomPainter {
  const _Squiggle({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final step = size.width / 6;
    final path = Path()..moveTo(0, mid);
    for (var i = 0; i < 6; i++) {
      path.quadraticBezierTo(step * i + step / 2, i.isEven ? 0 : size.height, step * (i + 1), mid);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Squiggle oldDelegate) => oldDelegate.color != color;
}

/// The five frames, to choose one for the byte.
/// A byte frame's name, shown under it in the frame picker and read out by screen readers.
String byteShapeName(ByteShape shape, AppLocalizations l10n) => switch (shape) {
  ByteShape.blob => l10n.byteShapeBlob,
  ByteShape.star => l10n.byteShapeStar,
  ByteShape.arch => l10n.byteShapeArch,
  ByteShape.ticket => l10n.byteShapeTicket,
  ByteShape.burst => l10n.byteShapeBurst,
};

class _ShapePicker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.x4,
          0,
          Spacing.x4,
          Spacing.x6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChoiceSheetTitle(AppLocalizations.of(context).dropByte),
            Text(
              AppLocalizations.of(context).byteShapeHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: Spacing.x6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final shape in ByteShape.values)
                  // Equal shares of the row, so five frames and their names fit on a small phone.
                  Expanded(
                    child: Semantics(
                    button: true,
                    label: byteShapeName(shape, l10n),
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Radii.container),
                      onTap: () => Navigator.pop(context, shape),
                      child: Padding(
                        padding: const EdgeInsets.all(Spacing.x1),
                        child: Column(
                          children: [
                            Ink(
                              width: 56,
                              height: 56,
                              decoration: ShapeDecoration(
                                shape: byteFrame(shape),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [procapIce, Color(0xFF4070D8)],
                                ),
                                // Lifted off the sheet, like the tiles in the + menu.
                                shadows: [
                                  BoxShadow(
                                    color: const Color(0xFF4070D8).withValues(alpha: 0.45),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: Spacing.x2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(byteShapeName(shape, l10n), style: theme.textTheme.labelMedium),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
