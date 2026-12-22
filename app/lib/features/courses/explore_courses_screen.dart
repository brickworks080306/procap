import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'course_card.dart';
import 'courses_repository.dart';

/// Explore > Courses: every approved course, newest approval first, loading more as it scrolls. Courses waiting for
/// review or turned down never show here.
class ExploreCoursesScreen extends ConsumerWidget {
  const ExploreCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.coursesTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(approvedCoursesProvider.future).then((_) {}, onError: (_) {}),
        child: switch (ref.watch(approvedCoursesProvider)) {
          AsyncValue(:final value?) when value.items.isEmpty => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                const Icon(Icons.school_outlined, size: 48),
                const SizedBox(height: Spacing.x3),
                Text(l10n.coursesNoneApproved, textAlign: TextAlign.center),
              ],
            ),
          AsyncValue(:final value?) => ListView.builder(
              padding: const EdgeInsets.all(Spacing.x4),
              itemCount: value.items.length + 1,
              itemBuilder: (context, index) {
                if (index == value.items.length) {
                  return LoadMoreFooter(
                    hasMore: value.hasMore,
                    error: value.loadMoreError,
                    onLoadMore: ref.read(approvedCoursesProvider.notifier).loadMore,
                  );
                }
                final course = value.items[index];
                return CourseCard(course: course, onTap: () => context.push('/profile/courses/${course.id}', extra: course));
              },
            ),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x4),
              children: [
                Text(friendlyErrorMessage(error, l10n)),
                TextButton.icon(
                  onPressed: () => ref.invalidate(approvedCoursesProvider),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.tryAgain),
                ),
              ],
            ),
          _ => const SkeletonList(),
        },
      ),
    );
  }
}
