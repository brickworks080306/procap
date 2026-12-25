import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/paged_list.dart';
import '../../core/procap_top_bar.dart';
import '../../core/theme/app_theme.dart';
import '../../core/view_tracker.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_photo.dart';
import 'add_tour_screen.dart';
import 'tour_video.dart';
import 'tours_repository.dart';
import '../../core/widgets/empty_state.dart';

/// The Tours tab: property videos, one per screen, swiped up for the next, like Instagram reels, and Add tour.
class ToursScreen extends ConsumerWidget {
  const ToursScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tours = ref.watch(toursProvider);
    return Scaffold(
      appBar: const ProcapTopBar(),
      body: Stack(
        children: [
          Positioned.fill(
            child: switch (tours) {
              AsyncValue(:final value?) when value.items.isEmpty => Center(
                child: EmptyState(icon: Icons.smart_display_outlined, text: l10n.toursEmpty),
              ),
              AsyncValue(:final value?) => _TourPages(list: value),
              AsyncValue(:final error?) => _Message(
                text: friendlyErrorMessage(error, l10n),
                onRetry: () => ref.invalidate(toursProvider),
              ),
              _ => const ColoredBox(color: Colors.black, child: _TourSkeleton()),
            },
          ),
          // Where Instagram puts the camera on Reels: the top right, always in reach.
          Positioned(
            top: Spacing.x3,
            right: Spacing.x3,
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () => addTour(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addTour),
            ),
          ),
        ],
      ),
    );
  }
}

/// How long a tour must play on screen to count as watched rather than swiped past.
const tourViewDwell = Duration(seconds: 2);

class _TourPages extends ConsumerWidget {
  const _TourPages({required this.list});

  final PagedList<Tour> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tours = list.items;
    final controller = ref.read(toursProvider.notifier);
    return ColoredBox(
      color: Colors.black,
      child: PageView.builder(
        scrollDirection: Axis.vertical,
        // One more page while more can load: it loads them, or offers Try again when that failed.
        itemCount: tours.length + (list.hasMore ? 1 : 0),
        onPageChanged: (index) {
          if (index >= tours.length - 2) controller.loadMore();
          // The next tour's cover, so it is on screen the moment the person swipes to it.
          if (tours.elementAtOrNull(index + 1)?.posterUrl case final next?) {
            unawaited(precacheImage(NetworkImage(next), context, onError: (_, _) {}));
          }
        },
        itemBuilder: (context, index) {
          // Keyed by tour, so after a refresh a page never keeps the player of the tour that was there before.
          if (index < tours.length) {
            final tour = tours[index];
            return ViewTracker(
              key: ValueKey(tour.id),
              subjectType: 'tour',
              subjectId: tour.id,
              scope: 'tours',
              dwell: tourViewDwell,
              child: _TourPage(tour: tour),
            );
          }
          final error = list.loadMoreError;
          return error == null
              ? const _TourSkeleton()
              : _Message(text: friendlyErrorMessage(error, l10n), onRetry: controller.loadMore, onVideo: true);
        },
      ),
    );
  }
}

/// One tour: the video with its author, place and caption over the bottom, above the floating menu.
class _TourPage extends ConsumerWidget {
  const _TourPage({required this.tour});

  final Tour tour;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const onVideo = TextStyle(color: Colors.white, shadows: [Shadow(blurRadius: 4)]);
    final caption = tour.caption;
    final locality = tour.locality;
    return Stack(
      fit: StackFit.expand,
      children: [
        // The cover shows at once; the video draws over it once it can play.
        if (tour.posterUrl case final poster?)
          Image.network(
            poster,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ref.watch(tourVideoProvider)(tour.videoUrl),
        Align(
          alignment: Alignment.bottomCenter,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
            child: Padding(
              // Clear of the floating menu, as the feed is.
              padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x8, Spacing.x4, 120),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(Radii.element),
                    onTap: () => context.push('/people/${tour.authorId}'),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PersonSquare(
                            name: tour.authorName,
                            photoPath: tour.authorPhotoPath,
                            size: 36,
                            ring: Colors.white,
                          ),
                          const SizedBox(width: Spacing.x2),
                          Flexible(
                            child: Text(
                              tour.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: onVideo.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (locality != null)
                    Row(
                      children: [
                        const Icon(Icons.place_outlined, size: 18, color: Colors.white),
                        const SizedBox(width: Spacing.x1),
                        Flexible(
                          child: Text(locality, style: onVideo, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  if (caption != null) ...[
                    const SizedBox(height: Spacing.x1),
                    Text(caption, style: onVideo, maxLines: 3, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A short line in the middle of the tab (nothing to show, or what went wrong), with Try again when it can help.
class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry, this.onVideo = false});

  final String text;
  final VoidCallback? onRetry;

  /// Drawn on the black video area rather than the page.
  final bool onVideo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final retry = onRetry;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: onVideo ? const TextStyle(color: Colors.white) : Theme.of(context).textTheme.bodyLarge,
            ),
            if (retry != null) ...[
              const SizedBox(height: Spacing.x4),
              FilledButton(onPressed: retry, child: Text(l10n.tryAgain)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A tour page while tours load: grey blocks where the author, place and caption go, on black like the videos.
class _TourSkeleton extends StatelessWidget {
  const _TourSkeleton();

  @override
  Widget build(BuildContext context) => Theme(
    data: darkTheme,
    child: const Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, 120),
        child: Skeleton(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SkeletonBox(width: 36, height: 36),
                  SizedBox(width: Spacing.x3),
                  SkeletonBox(width: 140, height: 16),
                ],
              ),
              SizedBox(height: Spacing.x3),
              SkeletonBox(width: 120, height: 14),
              SizedBox(height: Spacing.x2),
              SkeletonBox(width: 280, height: 14),
              SizedBox(height: Spacing.x2),
              SkeletonBox(width: 200, height: 14),
            ],
          ),
        ),
      ),
    ),
  );
}
