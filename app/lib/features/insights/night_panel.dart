import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// A chart's card, a night sky in both day and night mode, like the top of Insights.
class NightPanel extends StatelessWidget {
  const NightPanel({super.key, this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(Spacing.x4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [procapNightSky, procapMidnight],
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: procapCardHeadline),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title case final title?) ...[
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: Spacing.x4),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
