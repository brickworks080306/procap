import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/emoji_button.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../nearby/nearby_overview.dart';
import '../nearby/nearby_repository.dart';
import '../nearby/place_picker_screen.dart';
import 'feed_controller.dart';
import 'feed_repository.dart';

/// Same limit as the database.
const maxPostLength = 2000;

/// Write a post: text, up to [maxPhotosPerPost] photos, or both, and a place on the map if they like. One big Post button; after posting, the feed
/// shows the new post on top.
class NewPostScreen extends ConsumerStatefulWidget {
  const NewPostScreen({super.key, this.initialPhotos = const []});

  /// Photos already chosen from the + menu (gallery or camera).
  final List<Uint8List> initialPhotos;

  @override
  ConsumerState<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends ConsumerState<NewPostScreen> {
  final _bodyController = TextEditingController();
  late final List<Uint8List> _photos = [...widget.initialPhotos.take(maxPhotosPerPost)];
  PostPlace? _place;
  ListingKind? _kind;
  bool _sending = false;
  String? _error;

  bool get _canSend => (_bodyController.text.trim().isNotEmpty || _photos.isNotEmpty) && !_sending;

  @override
  void dispose() {
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final l10n = AppLocalizations.of(context);
    try {
      final photos = await pickPhotos(context, maxDimension: fullPhotoSize, limit: maxPhotosPerPost - _photos.length);
      setState(() {
        _photos.addAll(photos);
        _error = null;
      });
    } on UnsupportedPhotoException {
      setState(() => _error = l10n.photoNotSupported);
    }
  }

  Future<void> _addPlace() async {
    final place = await Navigator.of(context).push(MaterialPageRoute<PostPlace>(builder: (_) => const PlacePickerScreen()));
    if (place != null && mounted) setState(() => _place = place);
  }

  Future<void> _send() async {
    final userId = ref.read(authServiceProvider).currentUserId;
    if (!_canSend || userId == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Taken now: if the person leaves while photos upload, ref can no longer be used, but the post still saves.
    final providers = ProviderScope.containerOf(context, listen: false);
    final body = _bodyController.text.trim();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(feedRepositoryProvider).createPost(userId: userId, body: body.isEmpty ? null : body, photos: _photos, place: _place, kind: _kind);
      providers.invalidate(feedProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.posted)));
      if (mounted) context.pop();
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.writePost)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Spacing.x6,
            Spacing.x2,
            Spacing.x6,
            Spacing.x4 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error case final error?) ...[
                Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
                const SizedBox(height: Spacing.x2),
              ],
              FilledButton.icon(
                onPressed: _canSend ? _send : null,
                icon: _sending ? const ButtonSpinner() : const Icon(Icons.send),
                label: Text(l10n.postButton),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Spacing.x6),
        children: [
          TextField(
            controller: _bodyController,
            // With photos already chosen, the keyboard would cover them.
            autofocus: widget.initialPhotos.isEmpty,
            maxLines: null,
            minLines: 5,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [CodePointLimitFormatter(maxPostLength)],
            decoration: InputDecoration(
              hintText: l10n.newPostHint,
              suffixIcon: EmojiButton(
                controller: _bodyController,
                maxLength: maxPostLength,
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: Spacing.x4),
          if (_photos.isNotEmpty) ...[
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _photos.length,
                separatorBuilder: (context, index) => const SizedBox(width: Spacing.x2),
                itemBuilder: (context, index) => _PhotoThumbnail(
                  photo: _photos[index],
                  onRemove: _sending ? null : () => setState(() => _photos.removeAt(index)),
                ),
              ),
            ),
            const SizedBox(height: Spacing.x4),
          ],
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _sending || _photos.length >= maxPhotosPerPost ? null : _addPhotos,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(_photos.length >= maxPhotosPerPost ? l10n.photoLimitReached(maxPhotosPerPost) : l10n.addPhotos),
          ),
          const SizedBox(height: Spacing.x3),
          if (_place case final place?) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on),
              title: Text(place.name ?? l10n.placeAdded),
              trailing: IconButton(
                tooltip: l10n.removeLocation,
                onPressed: _sending
                    ? null
                    : () => setState(() {
                          _place = null;
                          _kind = null;
                        }),
                icon: const Icon(Icons.close),
              ),
            ),
            // The Map's filters find the post by this.
            Text(l10n.placeKindQuestion, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.x1),
            Wrap(
              spacing: Spacing.x2,
              children: [
                for (final kind in ListingKind.values)
                  ChoiceChip(
                    label: Text(listingKindLabel(l10n, kind)),
                    selected: _kind == kind,
                    onSelected: _sending ? null : (chosen) => setState(() => _kind = chosen ? kind : null),
                  ),
              ],
            ),
          ] else
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _sending ? null : _addPlace,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(l10n.addLocation),
            ),
        ],
      ),
    );
  }
}

/// A chosen photo, with a button to take it out of the post.
class _PhotoThumbnail extends StatelessWidget {
  const _PhotoThumbnail({required this.photo, required this.onRemove});

  final Uint8List photo;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.element),
            child: Image.memory(photo, width: 96, height: 96, fit: BoxFit.cover),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton.filledTonal(
              tooltip: AppLocalizations.of(context).removePhoto,
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      );
}
