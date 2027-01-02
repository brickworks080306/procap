import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/decode_width.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../levels/person_level.dart';
import 'stories_repository.dart';
import 'stories_row.dart';
import 'story_reply_bar.dart';
import 'story_video.dart';
import 'story_viewers_sheet.dart';

/// How long each photo story stays on screen before the next one. A video story stays as long as it plays.
const storyShowTime = Duration(seconds: 5);

/// Stories full screen and dark, like Instagram: a bar per story fills while it shows, then the next story plays and,
/// after a person's last one, the next person's. Tap the right of the screen to skip ahead, the left to go back.
/// Tap the name to see their profile, or write a reply at the bottom; the story waits meanwhile.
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

  /// Whether the photo or video on screen has loaded: its time starts then, not while it downloads.
  bool _ready = false;

  /// While the reader writes a reply, looks at who viewed the story, or visits the person's profile.
  bool _paused = false;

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
    _ready = false;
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
    _setPaused(true);
    await showAppSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => StoryViewersSheet(story: story));
    _setPaused(false);
  }

  Future<void> _showProfile() async {
    _setPaused(true);
    await context.push('/people/${_current.authorId}');
    _setPaused(false);
  }

  void _setPaused(bool paused) {
    if (!mounted) return;
    setState(() => _paused = paused);
    _play();
  }

  void _play() {
    if (_paused) {
      _timer.stop();
    } else if (_ready) {
      unawaited(_timer.forward());
    }
  }

  void _onReady() {
    _ready = true;
    _play();
  }

  void _onTap(TapUpDetails details) {
    // While writing, a tap outside the box only puts the keyboard away.
    if (_paused) return FocusScope.of(context).unfocus();
    details.localPosition.dx < MediaQuery.sizeOf(context).width / 3 ? _previous() : _next();
  }

  void _previous() {
    if (_story > 0) return _show(_author, _story - 1);
    if (_author > 0) return _show(_author - 1, 0);
    _timer.reset();
    _play();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final story = _current.stories[_story];
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Semantics(
          label: l10n.storyNext,
          onTap: _next,
          explicitChildNodes: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: _onTap,
            // A screen reader's tap has no place on the screen; the label around this moves on.
            excludeFromSemantics: true,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (story.isVideo)
                  StoryVideo(
                    key: ValueKey(story.id),
                    url: story.mediaUrl,
                    paused: _paused,
                    // The bar fills as the video plays; one that cannot play stays the usual time.
                    onReady: (length) {
                      if (length != null && length > Duration.zero) _timer.duration = length;
                      _onReady();
                    },
                  )
                else
                  Image.network(
                    story.mediaUrl,
                    key: ValueKey(story.id),
                    fit: BoxFit.contain,
                    cacheWidth: decodeWidth(context, MediaQuery.sizeOf(context).width),
                    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                      if (frame != null && !_ready) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && !_ready) _onReady();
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
                            Expanded(
                              child: InkWell(
                                onTap: _showProfile,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: 48),
                                  child: Row(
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
                                    ],
                                  ),
                                ),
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
                          )
                        else
                          // A new box for each story, so a half-written reply never goes to the next person.
                          StoryReplyBar(key: ValueKey(story.id), storyId: story.id, authorId: _current.authorId, onWriting: _setPaused),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
