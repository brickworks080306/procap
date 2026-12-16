import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/friendly_error_message.dart';
import '../../core/random_uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../core/video_picker.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import 'tours_repository.dart';

/// Asks record or choose, then opens [AddTourScreen]. Says "Tour posted" and refreshes the Tours tab once it is up.
Future<void> addTour(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final source = await chooseVideoSource(context);
  if (source == null || !context.mounted) return;
  final posted = await Navigator.of(
    context,
    rootNavigator: true,
  ).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => AddTourScreen(source: source)));
  if (posted != true) return;
  messenger.showSnackBar(SnackBar(content: Text(l10n.tourPosted)));
  ref.invalidate(toursProvider);
}

/// A new property tour: the video is recorded or chosen and shrunk first, then the person adds where it is and a line
/// about it, and posts. A failed upload keeps everything on screen for Try again.
class AddTourScreen extends ConsumerStatefulWidget {
  const AddTourScreen({super.key, required this.source});

  final ImageSource source;

  @override
  ConsumerState<AddTourScreen> createState() => _AddTourScreenState();
}

class _AddTourScreenState extends ConsumerState<AddTourScreen> {
  // One id for every try, so a retry finishes the same tour instead of starting a second one.
  final _id = randomUuid();
  final _place = TextEditingController();
  final _caption = TextEditingController();
  PickedVideo? _video;
  Object? _pickError;
  Object? _postError;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _pick();
  }

  @override
  void dispose() {
    _place.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _pickError = null);
    try {
      final video = await ref.read(videoPickerProvider).pick(widget.source);
      if (!mounted) return;
      if (video == null) return Navigator.pop(context, false);
      setState(() => _video = video);
    } catch (error) {
      if (mounted) setState(() => _pickError = error);
    }
  }

  Future<void> _post(PickedVideo video) async {
    setState(() {
      _posting = true;
      _postError = null;
    });
    String? text(TextEditingController field) => field.text.trim().isEmpty ? null : field.text.trim();
    try {
      await ref
          .read(toursRepositoryProvider)
          .post(
            id: _id,
            userId: ref.read(authServiceProvider).currentUserId!,
            video: video,
            caption: text(_caption),
            locality: text(_place),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _postError = error);
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final video = _video;
    final pickError = _pickError;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.newTourTitle)),
      body: SafeArea(
        child: switch ((video, pickError)) {
          (_, final error?) => _Problem(
            text: videoProblemMessage(error, l10n) ?? friendlyErrorMessage(error, l10n),
            action: l10n.chooseAnotherVideo,
            onAction: _pick,
          ),
          (null, _) => _Preparing(text: l10n.tourPreparing),
          (final video?, _) => _form(context, video),
        },
      ),
    );
  }

  Widget _form(BuildContext context, PickedVideo video) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final postError = _postError;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Spacing.x4),
            children: [
              _VideoPreview(video: video),
              const SizedBox(height: Spacing.x4),
              TextField(
                controller: _place,
                enabled: !_posting,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.tourPlaceLabel,
                  hintText: l10n.tourPlaceHint,
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: Spacing.x2),
              TextField(
                controller: _caption,
                enabled: !_posting,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.tourCaptionLabel),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Spacing.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_posting) ...[const LinearProgressIndicator(), const SizedBox(height: Spacing.x3)],
              if (postError != null) ...[
                Text(
                  friendlyErrorMessage(postError, l10n),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                const SizedBox(height: Spacing.x3),
              ],
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: _posting ? null : () => _post(video),
                icon: Icon(postError == null ? Icons.upload_rounded : Icons.refresh_rounded),
                label: Text(_posting ? l10n.postingTour : (postError == null ? l10n.postTour : l10n.tryAgain)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The video's first frame as a tall card with its length, or a plain dark card where the browser gave no frame.
class _VideoPreview extends StatelessWidget {
  const _VideoPreview({required this.video});

  final PickedVideo video;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final poster = video.poster;
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card),
        child: SizedBox(
          width: 160,
          height: 284,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (poster != null)
                Image.memory(poster, fit: BoxFit.cover, excludeFromSemantics: true)
              else
                const ColoredBox(
                  color: Colors.black87,
                  child: Icon(Icons.videocam_outlined, size: 48, color: Colors.white70),
                ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.x2),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(Radii.element),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.x2, vertical: Spacing.x1),
                      child: Text(
                        l10n.videoLength(video.length.inSeconds),
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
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

/// While the phone shrinks the video: a short line and a moving bar.
class _Preparing extends StatelessWidget {
  const _Preparing({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Spacing.x6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.movie_creation_outlined, size: 48),
          const SizedBox(height: Spacing.x3),
          Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: Spacing.x4),
          const SizedBox(width: 200, child: LinearProgressIndicator()),
        ],
      ),
    ),
  );
}

/// The video could not be used: why, and one button to choose another.
class _Problem extends StatelessWidget {
  const _Problem({required this.text, required this.action, required this.onAction});

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Spacing.x6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: Spacing.x4),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: onAction,
            icon: const Icon(Icons.video_library_outlined),
            label: Text(action),
          ),
        ],
      ),
    ),
  );
}
