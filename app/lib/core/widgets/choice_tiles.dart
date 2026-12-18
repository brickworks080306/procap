import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_sheet.dart';

/// One option in a choice sheet.
class Choice<T> {
  const Choice(this.value, this.icon, this.colour, this.label, this.hint);

  final T value;
  final IconData icon;
  final Color colour;
  final String label;
  final String hint;
}

/// A bottom sheet of big coloured tiles, two to a row, each with a one-line hint, so people who have never tried an
/// option can tell what it does. An odd last choice spans the row. Returns the chosen value, or null when closed.
Future<T?> showChoiceSheet<T>(BuildContext context, {required String title, required List<Choice<T>> choices}) =>
    showAppSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => _ChoiceSheet(title: title, choices: choices),
    );

class _ChoiceSheet<T> extends StatelessWidget {
  const _ChoiceSheet({required this.title, required this.choices});

  final String title;
  final List<Choice<T>> choices;

  @override
  Widget build(BuildContext context) {
    Widget tile(Choice<T> choice, {bool wide = false}) => ChoiceTile(
      wide: wide,
      icon: choice.icon,
      colour: choice.colour,
      label: choice.label,
      hint: choice.hint,
      onTap: () => Navigator.pop(context, choice.value),
    );
    final rows = <Widget>[
      for (var i = 0; i < choices.length; i += 2)
        i + 1 < choices.length
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tile(choices[i])),
                    const SizedBox(width: Spacing.x3),
                    Expanded(child: tile(choices[i + 1])),
                  ],
                ),
              )
            : tile(choices[i], wide: true),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceSheetTitle(title),
            for (final row in rows) ...[const SizedBox(height: Spacing.x3), row],
          ],
        ),
      ),
    );
  }
}

/// A sheet's title with a close button, as at the top of every choice sheet.
class ChoiceSheetTitle extends StatelessWidget {
  const ChoiceSheetTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
      IconButton(
        icon: const Icon(Icons.close),
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

/// A coloured tile with depth: a colour wash, a sheen, a thin rim and a soft shadow in its own colour.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.icon,
    required this.colour,
    required this.label,
    required this.hint,
    required this.onTap,
    this.wide = false,
  });

  /// The full-width tile: icon, words and a chevron in one row.
  final bool wide;

  final IconData icon;
  final Color colour;
  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(Radii.card);
    final badge = GlossyBadge(icon: icon, colour: colour);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: Spacing.x1),
        Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
    return Semantics(
      button: true,
      label: '$label. $hint',
      excludeSemantics: true,
      child: DecoratedBox(
        // Depth: a soft shadow in the tile's own colour.
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: colour.withValues(alpha: dark ? 0.22 : 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            // A colour wash from the top-left corner, a light sheen over it, and a thin rim.
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: colour.withValues(alpha: dark ? 0.35 : 0.45)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: dark ? 0.06 : 0.35),
                    colour.withValues(alpha: dark ? 0.26 : 0.24),
                  ),
                  colour.withValues(alpha: dark ? 0.10 : 0.12),
                ],
              ),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.x4),
                  child: wide
                      ? Row(
                          children: [
                            badge,
                            const SizedBox(width: Spacing.x4),
                            Expanded(child: words),
                            Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            badge,
                            const SizedBox(height: Spacing.x3),
                            words,
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The icon badge: a rounded square in the tile's colour, lighter at the top with a glossy highlight, lifted by
/// its own shadow.
class GlossyBadge extends StatelessWidget {
  const GlossyBadge({super.key, required this.icon, required this.colour});

  final IconData icon;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(colour, Colors.white, 0.3)!, colour],
        ),
        boxShadow: [BoxShadow(color: colour.withValues(alpha: 0.5), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 3,
            left: 5,
            right: 5,
            height: 20,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          Icon(icon, color: procapNavy),
        ],
      ),
    );
  }
}
