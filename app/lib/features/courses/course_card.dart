import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'courses_repository.dart';

/// "Free" or "₹99".
String coursePrice(AppLocalizations l10n, Course course) =>
    course.isFree ? l10n.courseFree : l10n.coursePrice(course.pricePaise ~/ 100);

/// The colours a course without a cover photo is drawn in.
const _coverTints = [procapViolet, procapMint, procapCoral, procapAmber];

/// The same colour for a course every time, so it is recognisable from its cover.
Color coverTint(String courseId) => _coverTints[courseId.codeUnits.fold(0, (sum, unit) => sum + unit) % _coverTints.length];

/// A drawn cover: navy fading into [tint], faint rings from the corner and [icon] in the middle.
class DrawnCover extends StatelessWidget {
  const DrawnCover({super.key, required this.tint, required this.icon, required this.height, this.iconSize = 44});

  final Color tint;
  final IconData icon;
  final double height;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [procapNavy, Color.lerp(procapNavy, tint, 0.55)!],
          ),
        ),
        child: CustomPaint(
          painter: _Rings(tint),
          child: Center(child: Icon(icon, size: iconSize, color: tint)),
        ),
      );
}

/// Faint rings spreading from the cover's corner, in the cover's colour.
class _Rings extends CustomPainter {
  const _Rings(this.tint);

  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = tint.withValues(alpha: 0.28);
    for (var radius = 24.0; radius < size.width * 1.2; radius += 22) {
      canvas.drawCircle(Offset(size.width, 0), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_Rings oldDelegate) => oldDelegate.tint != tint;
}

/// A course's cover photo, or a drawn cover in the course's own colour while it loads or when there is none.
class CourseCover extends StatelessWidget {
  const CourseCover({super.key, required this.course, this.height = 150, this.iconSize = 44});

  final Course course;
  final double height;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final drawn = DrawnCover(tint: coverTint(course.id), icon: Icons.school_outlined, height: height, iconSize: iconSize);
    final link = course.coverUrl;
    if (link == null) return drawn;
    return Image.network(link, height: height, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => drawn);
  }
}

/// One course in a list: its cover, name, who made it, how many lessons and the price.
class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.course, this.onTap});

  final Course course;
  final VoidCallback? onTap;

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
                CourseCover(course: course),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
