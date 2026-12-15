import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'event_logger.dart';

/// How long a post must stay on screen to count as viewed rather than skipped.
const viewDwell = Duration(seconds: 1);

/// Logs a "view" when at least half of [child] stayed on screen for [dwell] or longer, and a "skip" when it was
/// scrolled past sooner. The Home feed and Tours ranking learn from both (private.refresh_feed_signals).
class ViewTracker extends ConsumerStatefulWidget {
  const ViewTracker({
    super.key,
    required this.subjectType,
    required this.subjectId,
    required this.scope,
    this.dwell = viewDwell,
    required this.child,
  });

  /// What is being viewed, as the events table names it: 'post' or 'tour'.
  final String subjectType;
  final String subjectId;

  /// Which list shows it (a feed's hashtag, 'tours'): the same post can be on two lists kept alive at once.
  final String? scope;
  final Duration dwell;
  final Widget child;

  @override
  ConsumerState<ViewTracker> createState() => _ViewTrackerState();
}

class _ViewTrackerState extends ConsumerState<ViewTracker> {
  // Read up front: visibility is also reported after the child leaves the screen, when ref can no longer be used.
  late final EventLogger _events;
  late final EventLogger _viewCounter;

  /// When at least half of the child came on screen, on the frame clock (real time on a phone, the test clock in tests).
  Duration? _visibleSince;

  @override
  void initState() {
    super.initState();
    _events = ref.read(eventLoggerProvider);
    _viewCounter = ref.read(viewCounterProvider);
  }

  void _visibilityChanged(VisibilityInfo info) {
    final visible = info.visibleFraction >= 0.5;
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final since = _visibleSince;
    if (visible) {
      _visibleSince ??= now;
      return;
    }
    if (since == null) return;
    _visibleSince = null;
    final dwell = now - since;
    // The owner's view count takes everyone's views; the event (feed ranking) only those who allow it.
    if (dwell >= widget.dwell && widget.subjectType == 'post') _viewCounter.add({'post_id': widget.subjectId});
    _events.log(
      dwell >= widget.dwell ? 'view' : 'skip',
      subjectType: widget.subjectType,
      subjectId: widget.subjectId,
      properties: {'dwell_ms': dwell.inMilliseconds},
    );
  }

  @override
  Widget build(BuildContext context) => VisibilityDetector(
    key: ValueKey('view-${widget.scope}-${widget.subjectType}-${widget.subjectId}'),
    onVisibilityChanged: _visibilityChanged,
    child: widget.child,
  );
}
