import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'courses_repository.dart';

/// "Free" or "₹99".
String coursePrice(AppLocalizations l10n, Course course) =>
    course.isFree ? l10n.courseFree : l10n.coursePrice(course.pricePaise ~/ 100);

/// A course's cover photo, or a navy tile with a cap while it loads or when it cannot be shown.
class CourseCover extends StatelessWidget {
  const CourseCover({super.key, required this.url, this.height = 150});

  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: height,
      color: procapNavy,
      alignment: Alignment.center,
      child: const Icon(Icons.school_outlined, color: procapAmber, size: 40),
    );
    final link = url;
    if (link == null) return fallback;
    return Image.network(link, height: height, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);
  }
}

/// One course in a list: its cover, name, who made it, how many lessons and the price. [footer] adds a line under it
/// (the creator's own list shows the review there).
class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.course, this.onTap, this.footer});

  final Course course;
  final VoidCallback? onTap;
  final Widget? footer;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                CourseCover(url: course.coverUrl),
                Positioned(
                  right: Spacing.x3,
                  top: Spacing.x3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x1),
                    decoration: BoxDecoration(color: procapAmber, borderRadius: BorderRadius.circular(Radii.card)),
                    child: Text(coursePrice(l10n, course), style: theme.textTheme.labelLarge?.copyWith(color: procapNavy)),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(Spacing.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Spacing.x1,
                children: [
                  Text(course.title, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(
                    [if (course.creatorName.isNotEmpty) course.creatorName, l10n.coursesLessons(course.lessonCount)].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  ?footer,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
