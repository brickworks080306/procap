import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../levels/level_path.dart';
import '../levels/level_strip.dart';
import '../levels/levels_repository.dart';
import 'course_ideas.dart';

/// The level that unlocks selling your own courses: 5, Platinum (docs/intent/procap.md).
const sellCoursesLevel = 5;

/// Courses, from your own profile. From Platinum up it is your course studio (making courses arrives with the course
/// engine); below Platinum it shows how far you are from Platinum and what Platinum unlocks. Only the screen is gated: nothing is
/// written yet, so the server needs no check until courses can be made.
class CoursesScreen extends ConsumerWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final level = ref.watch(myLevelProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.coursesTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myLevelProvider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x4),
          children: switch (level) {
            AsyncValue(:final value?) => [
                if (value.level >= sellCoursesLevel) ..._studio(context, l10n) else ..._locked(context, l10n, value),
              ],
            AsyncValue(:final error?) => [
                Text(friendlyErrorMessage(error, l10n)),
                TextButton.icon(
                  onPressed: () => ref.invalidate(myLevelProvider),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.tryAgain),
                ),
              ],
            _ => const [Skeleton(child: SkeletonBox(height: 320))],
          },
        ),
      ),
    );
  }

  List<Widget> _locked(BuildContext context, AppLocalizations l10n, MyLevel level) => [
        _LockedHero(level: level),
        const SizedBox(height: Spacing.x6),
        _Perks(unlocked: false),
        const SizedBox(height: Spacing.x3),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => context.push('/profile/levels'),
          icon: const Icon(Icons.emoji_events_outlined),
          label: Text(l10n.coursesHowToEarn),
        ),
        const SizedBox(height: Spacing.x6),
        CourseIdeas(title: l10n.coursesIdeasLocked),
      ];

  List<Widget> _studio(BuildContext context, AppLocalizations l10n) => [
        const _StudioHero(),
        const SizedBox(height: Spacing.x6),
        _SectionTitle(l10n.coursesYours, Icons.video_library_outlined, procapAmber),
        const _NoCoursesYet(),
        const SizedBox(height: Spacing.x6),
        _Perks(unlocked: true),
        const SizedBox(height: Spacing.x6),
        CourseIdeas(title: l10n.coursesIdeas),
      ];
}

/// Below Platinum: a locked Platinum medal, how many points are left, and a bar towards Platinum.
class _LockedHero extends StatelessWidget {
  const _LockedHero({required this.level});

  final MyLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final goal = levelStarts[sellCoursesLevel - 1];
    final left = goal - level.points;
    return NavyPanel(
      padding: const EdgeInsets.all(Spacing.x4),
      child: Column(
        spacing: Spacing.x3,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              const LevelBadge(level: sellCoursesLevel, size: 88, icon: Icons.school_outlined, locked: true),
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: procapAmber, shape: BoxShape.circle),
                  child: const Icon(Icons.lock, size: 18, color: procapNavy),
                ),
              ),
            ],
          ),
          Text(l10n.coursesLockedTitle, textAlign: TextAlign.center, style: text.titleLarge?.copyWith(color: Colors.white)),
          Text(l10n.coursesLockedBody, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: procapCardHeadline)),
          const SizedBox(height: Spacing.x1),
          NavyProgress(value: (level.points / goal).clamp(0.0, 1.0)),
          Row(
            children: [
              Expanded(
                child: Text(l10n.coursesPointsOf(level.points, goal), style: text.bodySmall?.copyWith(color: procapCardHeadline)),
              ),
              Text(l10n.coursesPointsLeft(left), style: text.labelLarge?.copyWith(color: procapAmber)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Platinum and up: the studio's welcome, with Create a course (coming with the course engine).
class _StudioHero extends StatelessWidget {
  const _StudioHero();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return NavyPanel(
      padding: const EdgeInsets.all(Spacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.x3,
        children: [
          Row(
            spacing: Spacing.x3,
            children: [
              const LevelBadge(level: sellCoursesLevel, size: 64, icon: Icons.school_outlined),
              Expanded(child: Text(l10n.coursesStudioTitle, style: text.titleLarge?.copyWith(color: Colors.white))),
            ],
          ),
          Text(l10n.coursesStudioBody, style: text.bodyMedium?.copyWith(color: procapCardHeadline)),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: procapAmber,
              foregroundColor: procapNavy,
            ),
            onPressed: () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.coursesComingSoon))),
            icon: const Icon(Icons.add),
            label: Text(l10n.coursesCreate),
          ),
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

/// What Platinum unlocks: a lock on each row below Platinum, a tick from Platinum up.
class _Perks extends StatelessWidget {
  const _Perks({required this.unlocked});

  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final perks = [
      (Icons.video_call_outlined, procapCoral, l10n.coursesPerkCreate),
      (Icons.sell_outlined, procapMint, l10n.coursesPerkPrice),
      (Icons.groups_outlined, procapViolet, l10n.coursesPerkStudents),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(l10n.coursesWhatUnlocks, Icons.workspace_premium_outlined, procapViolet),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.x4, vertical: Spacing.x2),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            children: [
              for (final (icon, tint, label) in perks)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.x2),
                  child: Row(
                    spacing: Spacing.x3,
                    children: [
                      IconBubble(icon: icon, tint: tint),
                      Expanded(child: Text(label)),
                      Icon(unlocked ? Icons.check_circle : Icons.lock_outline,
                          size: 20, color: unlocked ? procapMint : colors.onSurfaceVariant),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.icon, this.tint);

  final String text;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.x3),
        child: Row(
          spacing: Spacing.x2,
          children: [
            IconBubble(icon: icon, size: 32, tint: tint),
            Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
          ],
        ),
      );
}
