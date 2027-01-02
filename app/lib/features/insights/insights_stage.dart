import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'insights_repository.dart';
import 'skyline_chart.dart';

/// Which figure the skyline shows.
enum InsightsTile { visits, reached, engagement, followers }

final insightsNumber = NumberFormat.decimalPattern('en_IN');

/// The top of Insights, a city at night in both day and night mode: the period, the chosen figure in big type, its
/// days as a skyline, and the four figures to choose from.
class InsightsStage extends StatefulWidget {
  const InsightsStage({
    super.key,
    required this.days,
    required this.onDays,
    required this.tile,
    required this.onTile,
    required this.summary,
    required this.trend,
  });

  final int days;
  final ValueChanged<int> onDays;
  final InsightsTile tile;
  final ValueChanged<InsightsTile> onTile;

  /// Null while it loads.
  final InsightsSummary? summary;
  final List<InsightsDay> trend;

  @override
  State<InsightsStage> createState() => _InsightsStageState();
}

class _InsightsStageState extends State<InsightsStage> {
  /// The day touched on the skyline; until then its best day is named.
  int? _day;

  @override
  void didUpdateWidget(InsightsStage old) {
    super.didUpdateWidget(old);
    if (old.days != widget.days || old.trend.length != widget.trend.length) _day = null;
  }

  int _dayValue(InsightsDay day) => switch (widget.tile) {
    InsightsTile.visits => day.profileVisits,
    InsightsTile.reached => day.postViews,
    InsightsTile.engagement => day.engagement,
    InsightsTile.followers => day.followersNet,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final summary = widget.summary;
    final values = [for (final day in widget.trend) _dayValue(day)];
    final best = values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
    final bestDay = l10n.insightsBestDay(insightsNumber.format(best));
    final date = DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());
    // The days count views, so under People reached the big figure is the views they add up to.
    final (label, now, before) = switch (widget.tile) {
      InsightsTile.visits => (l10n.insightsProfileVisits, summary?.profileVisits, summary?.previousProfileVisits),
      InsightsTile.reached => (l10n.insightsViews, summary?.postViews, summary?.previousPostViews),
      InsightsTile.engagement => (l10n.insightsEngagement, summary?.engagement, summary?.previousEngagement),
      InsightsTile.followers => (l10n.insightsFollowers, summary?.followersNet, summary?.previousFollowersNet),
    };
    final small = text.bodySmall?.copyWith(color: procapCardHeadline);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E1A40), procapMidnight],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(Spacing.x3),
            child: _Periods(days: widget.days, onDays: widget.onDays),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.x6, Spacing.x3, Spacing.x6, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.titleSmall?.copyWith(color: procapCardHeadline)),
                Text(
                  now == null ? '–' : insightsNumber.format(now),
                  style: text.displayLarge?.copyWith(
                    fontSize: 72,
                    height: 1.15,
                    letterSpacing: -2,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (now != null && before != null) _Change(now: now, before: before, days: widget.days),
              ],
            ),
          ),
          SkylineChart(
            values: values,
            chosen: _day ?? (best > 0 ? values.indexOf(best) : null),
            onChosen: (day) => setState(() => _day = day),
            label: '${widget.tile == InsightsTile.reached ? l10n.insightsViewsPerDay : l10n.insightsPerDay}. $bestDay',
          ),
          if (widget.trend.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(date.format(widget.trend.first.day), style: small),
                  Flexible(
                    child: Text(
                      _day == null ? bestDay : '${date.format(widget.trend[_day!].day)}: ${insightsNumber.format(values[_day!])}',
                      style: text.labelLarge?.copyWith(color: procapWindowLight),
                    ),
                  ),
                  Text(date.format(widget.trend.last.day), style: small),
                ],
              ),
            ),
          const SizedBox(height: Spacing.x4),
          for (final pair in const [
            [InsightsTile.visits, InsightsTile.reached],
            [InsightsTile.engagement, InsightsTile.followers],
          ])
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final tile in pair)
                    Expanded(
                      child: _Figure(
                        tile: tile,
                        summary: summary,
                        days: widget.days,
                        selected: tile == widget.tile,
                        onTap: () {
                          _day = null;
                          widget.onTile(tile);
                        },
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 7, 30 or 90 days, as one switch.
class _Periods extends StatelessWidget {
  const _Periods({required this.days, required this.onDays});

  final int days;
  final ValueChanged<int> onDays;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(99)),
      child: Row(
        children: [
          for (final period in insightPeriods)
            Expanded(
              child: Semantics(
                selected: period == days,
                button: true,
                child: Material(
                  color: period == days ? Colors.white : Colors.transparent,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onDays(period),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.center,
                      child: Text(
                        l10n.insightsDays(period),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: period == days ? procapNavy : procapCardHeadline,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One of the four figures; tapping it puts it on the skyline.
class _Figure extends StatelessWidget {
  const _Figure({required this.tile, required this.summary, required this.days, required this.selected, required this.onTap});

  final InsightsTile tile;
  final InsightsSummary? summary;
  final int days;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final summary = this.summary;
    final (label, value, now, before) = switch (tile) {
      InsightsTile.visits => (l10n.insightsProfileVisits, summary?.profileVisits, summary?.profileVisits, summary?.previousProfileVisits),
      InsightsTile.reached => (l10n.insightsReached, summary?.reached, summary?.postViews, summary?.previousPostViews),
      InsightsTile.engagement => (l10n.insightsEngagement, summary?.engagement, summary?.engagement, summary?.previousEngagement),
      InsightsTile.followers => (l10n.insightsFollowers, summary?.followersNet, summary?.followersNet, summary?.previousFollowersNet),
    };
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.white.withValues(alpha: selected ? 0.1 : 0),
        // Thin lines between the four, and a lit one over the chosen figure.
        shape: Border(
          top: BorderSide(color: selected ? procapWindowLight : Colors.white.withValues(alpha: 0.12), width: selected ? 2 : 1),
          right: tile == InsightsTile.visits || tile == InsightsTile.engagement
              ? BorderSide(color: Colors.white.withValues(alpha: 0.12))
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Spacing.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value == null ? '–' : insightsNumber.format(value),
                  style: text.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                ),
                Text(label, style: text.bodyMedium?.copyWith(color: procapCardHeadline)),
                const SizedBox(height: Spacing.x1),
                if (summary != null && value == null)
                  Text(l10n.insightsReachSoon, style: text.bodySmall?.copyWith(color: procapCardHeadline))
                else if (now != null && before != null)
                  _Change(now: now, before: before, days: days, short: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How a figure moved against the period before: green up, coral down. [short] leaves out which period.
class _Change extends StatelessWidget {
  const _Change({required this.now, required this.before, required this.days, this.short = false});

  final int now;
  final int before;
  final int days;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final up = now > before;
    final color = now == before ? procapCardHeadline : (up ? procapMint : procapCoral);
    final String brief, full;
    if (now == before) {
      brief = l10n.insightsSameShort;
      full = l10n.insightsSame(days);
    } else if (before <= 0) {
      // A percentage of nothing says nothing.
      brief = full = up ? l10n.insightsUpFrom(before) : l10n.insightsDownFrom(before);
    } else {
      final percent = ((now - before).abs() * 100 / before).round();
      brief = l10n.insightsPercent(percent);
      full = l10n.insightsPercentVs(percent, days);
    }
    return Row(
      spacing: Spacing.x1,
      children: [
        if (now != before)
          Icon(
            up ? Icons.arrow_upward : Icons.arrow_downward,
            size: 16,
            color: color,
            // 'Up from 0' already says it.
            semanticLabel: before <= 0 ? null : (up ? l10n.insightsMore : l10n.insightsFewer),
          ),
        Flexible(
          child: Text(
            short ? brief : full,
            semanticsLabel: full,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
