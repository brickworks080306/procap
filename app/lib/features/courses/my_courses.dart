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
              CourseCard(
                course: course,
                onTap: () => context.push('/profile/courses/${course.id}', extra: course),
                footer: _Review(course: course),
              ),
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

class _Review extends StatelessWidget {
  const _Review({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final (icon, colour, text) = switch (course.status) {
      CourseStatus.pending => (Icons.hourglass_top, colors.onSurfaceVariant, l10n.courseWaiting),
      CourseStatus.approved => (Icons.check_circle, procapMint, l10n.courseLive),
      CourseStatus.rejected => (Icons.cancel_outlined, colors.error, l10n.courseRejected(course.reviewNote ?? '')),
    };
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.x1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.x2,
        children: [
          Icon(icon, size: 18, color: colour),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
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
