import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../tours/tour_video.dart';
import 'course_card.dart';
import 'course_lesson_row.dart';
import 'courses_repository.dart';

/// One course: its cover, name, who made it, price, what people learn and its lessons. A lesson plays when the reader
/// may watch it (a free course, or their own); a paid course's lessons stay locked until buying arrives.
class CourseScreen extends ConsumerWidget {
  const CourseScreen({super.key, required this.courseId, this.course});

  final String courseId;

  /// The course as the list showed it, so the page opens at once; loaded by its id otherwise.
  final Course? course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final shown = course ?? ref.watch(courseProvider(courseId)).value;
    final loading = course == null && ref.watch(courseProvider(courseId)).isLoading;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.coursesTitle)),
      body: switch (shown) {
        final course? => _Details(course: course),
        null when loading => const SkeletonList(),
        null => Center(child: Text(l10n.courseNotFound)),
      },
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lessons = ref.watch(courseLessonsProvider(course.id));
    return ListView(
      children: [
        CourseCover(course: course, height: 220, iconSize: 64),
        Padding(
          padding: const EdgeInsets.all(Spacing.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.x2,
            children: [
              Text(course.title, style: theme.textTheme.headlineSmall),
              Text(course.creatorName, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
              Row(
                spacing: Spacing.x2,
                children: [
                  Chip(avatar: const Icon(Icons.sell_outlined, size: 18), label: Text(coursePrice(l10n, course))),
                  Chip(
                    avatar: const Icon(Icons.play_lesson_outlined, size: 18),
                    label: Text(l10n.coursesLessons(course.lessonCount)),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.x2),
              Text(course.description),
              const SizedBox(height: Spacing.x4),
              Text(l10n.courseLessonsHeading, style: theme.textTheme.titleMedium),
            ],
          ),
        ),
        ...switch (lessons) {
          AsyncValue(:final value?) => [
            if (value.any((lesson) => lesson.videoUrl == null)) const _BuyingSoon(),
            _LessonList(lessons: value),
          ],
          AsyncValue(:final error?) => [
            ListTile(
              title: Text(friendlyErrorMessage(error, l10n)),
              trailing: TextButton(
                onPressed: () => ref.invalidate(courseLessonsProvider(course.id)),
                child: Text(l10n.tryAgain),
              ),
            ),
          ],
          _ => [const SkeletonList(rows: 3)],
        },
        const SizedBox(height: Spacing.x6),
      ],
    );
  }
}

/// Paid lessons stay locked until buying arrives: said once, above the lessons, in a tinted note.
class _BuyingSoon extends StatelessWidget {
  const _BuyingSoon();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x3),
      padding: const EdgeInsets.all(Spacing.x3),
      decoration: BoxDecoration(
        color: procapAmber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: Row(
        spacing: Spacing.x2,
        children: [
          Icon(Icons.info_outline, size: 20, color: colors.onSurface),
          Expanded(child: Text(AppLocalizations.of(context).courseBuyingSoon, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}

/// The lessons in one framed card, numbered, each with its length; a lesson plays when its video may be watched.
class _LessonList extends StatelessWidget {
  const _LessonList({required this.lessons});

  final List<CourseLesson> lessons;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // A Material, not a coloured box, so each lesson's tap ripple shows.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
      child: Material(
        color: colors.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: Column(
          children: [
            for (final (index, lesson) in lessons.indexed) ...[
              if (index > 0)
                Divider(height: 1, indent: Spacing.x4, endIndent: Spacing.x4, color: colors.outlineVariant),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: procapAmber,
                  foregroundColor: procapNavy,
                  child: Text('${lesson.position}'),
                ),
                title: Text(lesson.title),
                subtitle: Text(lessonLength(lesson.length)),
                trailing: lesson.videoUrl == null
                    ? Icon(Icons.lock_outline, color: colors.onSurfaceVariant)
                    : const Icon(Icons.play_circle_fill, color: procapAmber, size: 32),
                onTap: switch (lesson.videoUrl) {
                  final url? => () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _LessonPlayer(title: lesson.title, url: url),
                    ),
                  ),
                  null => null,
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A lesson's video, full screen on black, like a tour.
class _LessonPlayer extends ConsumerWidget {
  const _LessonPlayer({required this.title, required this.url});

  final String title;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(title: Text(title), backgroundColor: Colors.black, foregroundColor: Colors.white),
    body: ref.watch(tourVideoProvider)(url),
  );
}
