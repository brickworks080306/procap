import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../levels/level_strip.dart';
import 'course_card.dart';
import 'courses_repository.dart';

/// The creator's own courses on the studio, each with where its review stands: waiting, live in Explore, or not
/// approved with the team's reason.
class MyCourses extends ConsumerWidget {
  const MyCourses({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(myCoursesProvider)) {
      AsyncValue(:final value?) when value.isEmpty => const _NoCoursesYet(),
      AsyncValue(:final value?) => Column(
          children: [
            for (final course in value)
              _MyCourseTile(course: course, onTap: () => context.push('/profile/courses/${course.id}', extra: course)),
          ],
        ),
      AsyncValue(:final error?) => TextButton(
          onPressed: () => ref.invalidate(myCoursesProvider),
          child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'),
        ),
      _ => const Skeleton(child: SkeletonBox(height: 120)),
    };
  }
}

/// One of the creator's courses, compact so several fit on the screen: a small cover, the name, lessons and price,
/// and where its review stands.
class _MyCourseTile extends StatelessWidget {
  const _MyCourseTile({required this.course, required this.onTap});

  final Course course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: Spacing.x3),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.x3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.x3,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(Radii.card / 2),
                child: SizedBox(width: 88, child: CourseCover(course: course, height: 88, iconSize: 32)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Spacing.x1,
                  children: [
                    Text(course.title, style: theme.textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(
                      '${l10n.coursesLessons(course.lessonCount)} · ${coursePrice(l10n, course)}',
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    _ReviewLabel(course: course),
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

/// Where the review stands, as a coloured label: waiting (grey), live in Explore (green), or not approved with the
/// team's reason (red).
class _ReviewLabel extends StatelessWidget {
  const _ReviewLabel({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final light = theme.brightness == Brightness.light;
    final (icon, tint, text) = switch (course.status) {
      CourseStatus.pending => (Icons.hourglass_top, colors.onSurfaceVariant, l10n.courseWaiting),
      CourseStatus.approved => (Icons.check_circle, procapMint, l10n.courseLive),
      CourseStatus.rejected => (Icons.cancel_outlined, colors.error, l10n.courseRejected(course.reviewNote ?? '')),
    };
    // Darkened by day, like IconBubble, so the words keep their contrast on the pale label.
    final ink = light ? Color.lerp(tint, Colors.black, 0.35)! : tint;
    return Container(
      margin: const EdgeInsets.only(top: Spacing.x1),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.x2, vertical: Spacing.x1),
      decoration: BoxDecoration(color: tint.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(Radii.card / 2)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.x1,
        children: [
          Icon(icon, size: 16, color: ink),
          Flexible(child: Text(text, style: theme.textTheme.labelMedium?.copyWith(color: ink))),
        ],
      ),
    );
  }
}

class _NoCoursesYet extends StatelessWidget {
  const _NoCoursesYet();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(Spacing.x4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        spacing: Spacing.x3,
        children: [
          const IconBubble(icon: Icons.ondemand_video_outlined, tint: procapAmber),
          Expanded(child: Text(AppLocalizations.of(context).coursesNoneYet)),
        ],
      ),
    );
  }
}
