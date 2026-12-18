import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/decode_width.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../levels/person_level.dart';
import 'stories_repository.dart';
import 'stories_row.dart';
import 'story_video.dart';
import 'story_viewers_sheet.dart';

/// How long each photo story stays on screen before the next one. A video story stays as long as it plays.
const storyShowTime = Duration(seconds: 5);

/// Stories full screen and dark, like Instagram: a bar per story fills while it shows, then the next story plays and,
/// after a person's last one, the next person's. Tap the right of the screen to skip ahead, the left to go back.
class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({super.key, required this.authors, required this.start, required this.myId, required this.onSeen});

  /// Everyone in the row, in the row's order.
  final List<StoryAuthor> authors;

  /// Whose stories to start with.
  final StoryAuthor start;

  /// The reader; their own stories are never marked as seen.
  final String? myId;

  /// Called the first time each story by someone else comes on screen.
  final void Function(Story story) onSeen;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> with SingleTickerProviderStateMixin {
  late int _author = widget.authors.indexOf(widget.start);
  // Each person starts at their first unseen story, as on Instagram.
  late int _story = _firstUnseen(widget.start);
  final Set<String> _reported = {};

  late final _timer = AnimationController(vsync: this, duration: storyShowTime)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _next();
    });

  StoryAuthor get _current => widget.authors[_author];

  int _firstUnseen(StoryAuthor author) {
    final index = author.stories.indexWhere((story) => !story.seen);
    return index == -1 ? 0 : index;
  }

  @override
  void initState() {
    super.initState();
    _markSeen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _preloadNext();
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  void _markSeen() {
    final story = _current.stories[_story];
    if (_current.authorId == widget.myId || story.seen || !_reported.add(story.id)) return;
    widget.onSeen(story);
  }

  void _show(int author, int story) {
    setState(() {
      _author = author;
      _story = story;
    });
    _timer
      ..duration = storyShowTime
      ..reset();
    _markSeen();
    _preloadNext();
  }

  /// Fetches the story after this one now, so it appears at once instead of after a black pause.
  void _preloadNext() {
    final Story? next;
    if (_story + 1 < _current.stories.length) {
      next = _current.stories[_story + 1];
    } else if (_author + 1 < widget.authors.length) {
      final author = widget.authors[_author + 1];
      next = author.stories[_firstUnseen(author)];
    } else {
      next = null;
    }
    // A failed preload is ignored: the story shows its own broken-photo icon when it comes up.
    if (next == null || next.isVideo) return;
    // The same size as the Image below decodes it at, so the preloaded copy is the one it finds.
    final photo = ResizeImage(NetworkImage(next.mediaUrl), width: decodeWidth(context, MediaQuery.sizeOf(context).width));
    unawaited(precacheImage(photo, context, onError: (_, _) {}));
  }

  void _next() {
    if (_story + 1 < _current.stories.length) return _show(_author, _story + 1);
    if (_author + 1 < widget.authors.length) return _show(_author + 1, _firstUnseen(widget.authors[_author + 1]));
    Navigator.pop(context);
  }

  /// Your own story: who viewed it, in a sheet. The story waits while the sheet is open.
  Future<void> _showViewers(Story story) async {
    _timer.stop();
    await showAppSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => StoryViewersSheet(story: story));
    if (mounted && _timer.value > 0) unawaited(_timer.forward());
  }

  void _previous() {
    if (_story > 0) return _show(_author, _story - 1);
    if (_author > 0) return _show(_author - 1, 0);
    _timer.reset();
    unawaited(_timer.forward());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final story = _current.stories[_story];
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => details.localPosition.dx < MediaQuery.sizeOf(context).width / 3 ? _previous() : _next(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (story.isVideo)
                StoryVideo(
                  key: ValueKey(story.id),
                  url: story.mediaUrl,
                  // The bar fills as the video plays; one that cannot play stays the usual time.
                  onReady: (length) {
                    if (length != null && length > Duration.zero) _timer.duration = length;
                    unawaited(_timer.forward());
                  },
                )
              else
                Image.network(
                  story.mediaUrl,
                  key: ValueKey(story.id),
                  fit: BoxFit.contain,
                  cacheWidth: decodeWidth(context, MediaQuery.sizeOf(context).width),
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                    // The time starts once the photo is on screen, not while it downloads.
                    if (frame != null && !_timer.isAnimating && _timer.value == 0) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && !_timer.isAnimating) unawaited(_timer.forward());
                      });
                    }
                    return child;
                  },
                  errorBuilder: (context, error, stack) => const Center(child: Icon(Icons.broken_image_outlined, size: 48)),
                ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedBuilder(
                        animation: _timer,
                        builder: (context, _) => Row(
                          spacing: 4,
                          children: [
                            for (var i = 0; i < _current.stories.length; i++)
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: i < _story ? 1 : (i == _story ? _timer.value : 0),
                                  minHeight: 3,
                                  borderRadius: BorderRadius.circular(99),
                                  color: Colors.white,
                                  backgroundColor: Colors.white24,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Spacing.x3),
                      Row(
                        children: [
                          LevelPhoto(personId: _current.authorId, name: _current.name, photoPath: _current.photoPath, size: 36),
                          const SizedBox(width: Spacing.x3),
                          Expanded(
                            child: Text.rich(
                              TextSpan(children: [
                                TextSpan(text: _current.authorId == widget.myId ? l10n.yourStory : _current.name),
                                TextSpan(
                                  text: '  ${storyAge(story.createdAt, DateTime.now(), l10n)}',
                                  style: const TextStyle(fontFamily: procapMono, fontSize: 12, color: Colors.white70),
                                ),
                              ]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                            ),
                          ),
                          IconButton(
                            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const Spacer(),
                      if (_current.authorId == widget.myId)
                        Center(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(0, 48)),
                            onPressed: () => _showViewers(story),
                            icon: const Icon(Icons.visibility_outlined),
                            label: Text(l10n.storyViewedBy(story.viewCount)),
                          ),
                        ),
                    ],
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
