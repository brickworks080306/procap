import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// What a screen shows when it has nothing yet: a picture of what goes here, then one short line saying what to do.
/// Every empty screen uses it, so they all look and sit the same.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x6, Spacing.x8, Spacing.x6, Spacing.x6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(color: colors.primaryContainer, shape: BoxShape.circle),
              child: Padding(
                padding: const EdgeInsets.all(Spacing.x4),
                child: Icon(icon, size: 32, color: colors.onPrimaryContainer),
              ),
            ),
          ),
          const SizedBox(height: Spacing.x4),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
