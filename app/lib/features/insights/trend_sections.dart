import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'insights_repository.dart';
import 'light_trail_chart.dart';
import 'night_panel.dart';
import 'share_ring.dart';

/// The period's days as charts: how people react, how followers grew, and which weekdays people see the posts.
class TrendSections extends StatelessWidget {
  const TrendSections({super.key, required this.trend});

  /// One entry per day, oldest first, at least one.
  final List<InsightsDay> trend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    int sum(int Function(InsightsDay day) of) => trend.fold(0, (total, day) => total + of(day));
    final likes = sum((day) => day.likes);
    final comments = sum((day) => day.comments);
    final shares = sum((day) => day.shares);
    var followers = 0;
    final growth = [for (final day in trend) followers += day.followersNet];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.x6,
      children: [
        NightPanel(
          title: l10n.insightsReactions,
          child: likes + comments + shares == 0
              ? Text(l10n.insightsReactionsEmpty)
              : ShareRing(parts: reactionParts(l10n, likes: likes, comments: comments, shares: shares)),
        ),
        if (trend.any((day) => day.followersNet != 0))
          NightPanel(
            title: l10n.insightsFollowerGrowth,
            child: LightTrailChart(
              days: [for (final day in trend) day.day],
              values: growth,
              color: chartGreen,
              addsUp: true,
              label: l10n.insightsFollowerGrowth,
            ),
          ),
        // One week has each weekday once, which the skyline already shows.
        if (trend.length > 7 && trend.any((day) => day.postViews > 0)) _Weekdays(trend: trend),
      ],
    );
  }
}

/// The seven weekdays as windows: the more people see the posts on a day, the brighter its window.
class _Weekdays extends StatelessWidget {
  const _Weekdays({required this.trend});

  final List<InsightsDay> trend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Averages, because a period can hold one Monday more than Sundays. Monday first.
    final averages = [
      for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++)
        () {
          final views = [for (final day in trend) if (day.day.weekday == weekday) day.postViews];
          return (views.fold(0, (total, count) => total + count) / views.length).round();
        }(),
    ];
    final best = averages.reduce((a, b) => a > b ? a : b);
    // 4 January 2027 is a Monday.
    String name(DateFormat format, int index) => format.format(DateTime(2027, 1, 4 + index));
    return NightPanel(
      title: l10n.insightsWeekdays,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.x3,
        children: [
          Row(
            spacing: Spacing.x1,
            children: [
              for (final (index, views) in averages.indexed)
                Expanded(
                  child: Column(
                    spacing: Spacing.x1,
                    children: [
                      Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(Radii.inner),
                          color: Color.lerp(procapNavy, procapWindowLight, best == 0 ? 0 : (views / best) * (views / best)),
                          boxShadow: [if (views == best) BoxShadow(color: procapWindowLight.withValues(alpha: 0.5), blurRadius: 12)],
                        ),
                        padding: const EdgeInsets.all(Spacing.x1),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            NumberFormat.compact().format(views),
                            style: text.labelLarge?.copyWith(color: views * views > best * best * 0.4 ? procapMidnight : Colors.white),
                          ),
                        ),
                      ),
                      Text(name(DateFormat.E(locale), index), maxLines: 1, style: text.bodySmall?.copyWith(color: procapCardHeadline)),
                    ],
                  ),
                ),
            ],
          ),
          Text(
            l10n.insightsBestWeekday(name(DateFormat.EEEE(locale), averages.indexOf(best))),
            style: text.labelLarge?.copyWith(color: procapWindowLight),
          ),
        ],
      ),
    );
  }
}
