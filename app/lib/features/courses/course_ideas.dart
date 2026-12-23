import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'course_card.dart';

/// A row of course ideas an associate could teach, each on a drawn cover in its own colour. They are suggestions,
/// not courses anyone can buy: real courses come from the course engine.
class CourseIdeas extends StatelessWidget {
  const CourseIdeas({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ideas = [
      (l10n.coursesIdeaRera, Icons.gavel_outlined, procapViolet, 5),
      (l10n.coursesIdeaLoans, Icons.account_balance_outlined, procapMint, 6),
      (l10n.coursesIdeaSiteVisit, Icons.directions_walk_outlined, procapCoral, 4),
      (l10n.coursesIdeaClosing, Icons.handshake_outlined, procapAmber, 7),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Spacing.x3),
        SizedBox(
          height: 212,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ideas.length,
            separatorBuilder: (_, _) => const SizedBox(width: Spacing.x3),
            itemBuilder: (context, index) {
              final (name, icon, tint, lessons) = ideas[index];
              return _IdeaCard(name: name, icon: icon, tint: tint, lessons: l10n.coursesLessons(lessons));
            },
          ),
        ),
      ],
    );
  }
}

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({required this.name, required this.icon, required this.tint, required this.lessons});

  final String name;
  final IconData icon;
  final Color tint;
  final String lessons;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: 180,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DrawnCover(tint: tint, icon: icon, height: 110),
          Padding(
            padding: const EdgeInsets.all(Spacing.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Spacing.x1,
              children: [
                Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                Row(
                  spacing: Spacing.x1,
                  children: [
                    Icon(Icons.play_lesson_outlined, size: 16, color: colors.onSurfaceVariant),
                    Text(lessons, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
