import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/decode_width.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import 'bytes_repository.dart';
import 'bytes_row.dart';

/// The newest page of the reader's own bytes, live and expired.
final myBytesProvider = FutureProvider.autoDispose<List<MyByte>>((ref) {
  final userId = ref.watch(authServiceProvider).currentUserId;
  return userId == null ? Future.value(const []) : ref.watch(bytesRepositoryProvider).myBytes(userId);
});

/// "Your bytes" in the Bytes row, next to Drop a byte: your newest byte's frame, with how many are live. Opens every
/// byte you have dropped. Hidden until you drop your first.
class MyBytesButton extends ConsumerWidget {
  const MyBytesButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myBytesProvider).value ?? const [];
    if (mine.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = ProcapColors.of(context);
    final liveCount = mine.where((byte) => byte.live).length;
    return Semantics(
      button: true,
      label: liveCount == 0 ? l10n.yourBytes : l10n.yourBytesLabel(liveCount),
      excludeSemantics: true,
      child: InkWell(
        customBorder: byteFrame(mine.first.shape),
        onTap: () => Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(builder: (context) => const MyBytesScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.only(right: Spacing.x3),
          child: Column(
            children: [
              SizedBox.square(
                dimension: byteBubbleSize,
                child: Stack(
                  children: [
                    ByteRing(shape: mine.first.shape, opened: liveCount == 0, child: _FramedPhoto(byte: mine.first)),
                    if (liveCount > 0)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: CircleAvatar(
                          radius: 10,
                          backgroundColor: colors.pin,
                          child: Text('$liveCount', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: colors.onPin)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.x1 + 2),
              SizedBox(
                width: byteBubbleSize + 8,
                child: Text(
                  l10n.yourBytes,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onTile),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every byte you have dropped, newest first: the live ones with how long each has left, then earlier ones with the
/// day you dropped them (only you see those). Tap one to see it full size.
class MyBytesScreen extends ConsumerStatefulWidget {
  const MyBytesScreen({super.key});

  @override
  ConsumerState<MyBytesScreen> createState() => _MyBytesScreenState();
}

class _MyBytesScreenState extends ConsumerState<MyBytesScreen> {
  /// Pages after the first, loaded with Show more.
  final List<MyByte> _older = [];
  bool _loadingMore = false;
  bool _reachedEnd = false;

  Future<void> _refresh() async {
    setState(() {
      _older.clear();
      _reachedEnd = false;
    });
    await ref.refresh(myBytesProvider.future).then((_) {}, onError: (_) {});
  }

  Future<void> _loadMore(List<MyByte> shown) async {
    final userId = ref.read(authServiceProvider).currentUserId;
    if (userId == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(bytesRepositoryProvider).myBytes(userId, before: shown.last.createdAt);
      if (!mounted) return;
      setState(() {
        _older.addAll(page);
        _reachedEnd = page.length < myBytesPageSize;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, AppLocalizations.of(context)))));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.yourBytes)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: switch (ref.watch(myBytesProvider)) {
          AsyncValue(:final value?) when value.isEmpty => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [Text(l10n.myBytesEmpty, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center)],
            ),
          AsyncValue(:final value?) => _byteSections([...value, ..._older], canLoadMore: value.length == myBytesPageSize && !_reachedEnd),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                TextButton(onPressed: () => ref.invalidate(myBytesProvider), child: Text(l10n.tryAgain)),
              ],
            ),
          _ => const Padding(padding: EdgeInsets.all(Spacing.x4), child: SkeletonList(rows: 3)),
        },
      ),
    );
  }

  Widget _byteSections(List<MyByte> bytes, {required bool canLoadMore}) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final live = [for (final byte in bytes) if (byte.live) byte];
    final earlier = [for (final byte in bytes) if (!byte.live) byte];
    Widget heading(String text, [String? note]) => SliverPadding(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x4, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: theme.textTheme.titleMedium),
                if (note != null) Text(note, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        );
    Widget grid(List<MyByte> section) => SliverPadding(
          padding: const EdgeInsets.all(Spacing.x4),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: Spacing.x4,
              crossAxisSpacing: Spacing.x3,
              childAspectRatio: 0.8,
            ),
            itemCount: section.length,
            itemBuilder: (context, index) => _MyByteTile(byte: section[index]),
          ),
        );
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (live.isNotEmpty) ...[heading(l10n.bytesLiveNow), grid(live)],
        if (earlier.isNotEmpty) ...[heading(l10n.bytesEarlier, l10n.bytesEarlierNote), grid(earlier)],
        if (canLoadMore)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x8),
            sliver: SliverToBoxAdapter(
              child: _loadingMore
                  ? const Center(child: CircularProgressIndicator())
                  : TextButton(onPressed: () => _loadMore(bytes), child: Text(l10n.showMore)),
            ),
          ),
      ],
    );
  }
}

class _MyByteTile extends StatelessWidget {
  const _MyByteTile({required this.byte});

  final MyByte byte;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final when = byte.live ? l10n.byteHoursLeft(byte.expiresAt.difference(DateTime.now()).inHours.clamp(0, 24)) : _droppedOn(context);
    return Semantics(
      button: true,
      label: [?byte.caption, when].join(', '),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(fullscreenDialog: true, builder: (context) => _MyByteFullScreen(byte: byte)),
        ),
        child: Column(
          children: [
            Expanded(child: _FramedPhoto(byte: byte)),
            const SizedBox(height: Spacing.x1),
            Text(
              when,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  /// "4 Dec", or "4 Dec 2025" for an earlier year.
  String _droppedOn(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final local = byte.createdAt.toLocal();
    final format = local.year == DateTime.now().year ? DateFormat.MMMd(locale) : DateFormat.yMMMd(locale);
    return format.format(local);
  }
}

/// The byte's photo inside its frame.
class _FramedPhoto extends StatelessWidget {
  const _FramedPhoto({required this.byte});

  final MyByte byte;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: byteFrame(byte.shape)),
        child: ColoredBox(
          color: theme.colorScheme.primaryContainer,
          child: LayoutBuilder(
            builder: (context, box) => Image.network(
              byte.photoUrl,
              fit: BoxFit.cover,
              cacheWidth: coverDecodeWidth(context, box.biggest),
              errorBuilder: (context, error, stack) => Icon(Icons.broken_image_outlined, color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}

class _MyByteFullScreen extends StatelessWidget {
  const _MyByteFullScreen({required this.byte});

  final MyByte byte;

  @override
  Widget build(BuildContext context) => Theme(
        data: darkTheme,
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.transparent, title: byte.caption == null ? null : Text(byte.caption!)),
          body: Center(
            child: Image.network(
              byte.photoUrl,
              fit: BoxFit.contain,
              cacheWidth: decodeWidth(context, MediaQuery.sizeOf(context).width),
              errorBuilder: (context, error, stack) => const Icon(Icons.broken_image_outlined, size: 48),
            ),
          ),
        ),
      );
}
