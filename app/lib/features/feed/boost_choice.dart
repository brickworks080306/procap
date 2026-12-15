import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/decode_width.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'post.dart';

/// The Boost screen's answer at the top: the post being boosted, then one big number (how many times it will be
/// shown) that counts to its new value whenever a choice changes it, and how many a day.
class BoostEstimate extends StatelessWidget {
  const BoostEstimate({super.key, required this.views, required this.perDayLine, required this.post});

  final int views;
  final String perDayLine;
  final Post post;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final on = scheme.onPrimary;
    final photo = post.photos.isEmpty ? null : post.photos.first.previewUrl;
    final number = NumberFormat.decimalPattern('en_IN');
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(Radii.card)),
        child: Stack(
          children: [
            // A large faded megaphone for depth; it says nothing a reader needs.
            PositionedDirectional(
              end: -Spacing.x6,
              bottom: -Spacing.x6,
              child: ExcludeSemantics(child: Icon(Icons.campaign, size: 150, color: on.withValues(alpha: 0.08))),
            ),
            Padding(
              padding: const EdgeInsets.all(Spacing.x4 + 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(Radii.element),
                        child: SizedBox.square(
                          dimension: 44,
                          child: photo == null
                              ? ColoredBox(color: on.withValues(alpha: 0.14), child: Icon(Icons.format_quote, color: on))
                              : Image.network(photo, fit: BoxFit.cover, cacheWidth: decodeWidth(context, 44), errorBuilder: (_, _, _) => ColoredBox(color: on.withValues(alpha: 0.14))),
                        ),
                      ),
                      const SizedBox(width: Spacing.x3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.boostYourPost, style: text.bodySmall?.copyWith(color: on.withValues(alpha: 0.75))),
                            Text(post.body ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelLarge?.copyWith(color: on)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.x4),
                  Text(l10n.boostShownAbout, style: text.bodyMedium?.copyWith(color: on.withValues(alpha: 0.8))),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: views.toDouble()),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => Text(
                      number.format(value.round()),
                      style: text.headlineSmall?.copyWith(color: on, fontSize: 44, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -1),
                    ),
                  ),
                  Text(l10n.boostHeroCaption, style: text.bodyMedium?.copyWith(color: on)),
                  const SizedBox(height: Spacing.x3),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x1 + 2),
                    decoration: BoxDecoration(color: on.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(Radii.card)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 16, color: on),
                        const SizedBox(width: Spacing.x2),
                        Flexible(child: Text(perDayLine, style: text.labelMedium?.copyWith(color: on))),
                      ],
                    ),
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

/// One numbered question with a line saying what the answer changes, and its choices side by side.
class BoostQuestion extends StatelessWidget {
  const BoostQuestion({super.key, required this.step, required this.title, required this.hint, required this.choices});

  final int step;
  final String title;
  final String hint;
  final List<BoostChoice> choices;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: scheme.primaryContainer,
                child: Text('$step', style: text.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: Spacing.x2),
              Expanded(child: Text(title, style: text.titleMedium)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 34, top: 2, bottom: Spacing.x3),
            child: Text(hint, style: text.bodySmall),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, choice) in choices.indexed) ...[
                  if (index > 0) const SizedBox(width: Spacing.x2),
                  Expanded(child: choice),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A big tappable card: what it is, and what it gives. The chosen one is filled and ticked.
class BoostChoice extends StatelessWidget {
  const BoostChoice({super.key, this.icon, required this.title, required this.subtitle, required this.selected, required this.onTap});

  final IconData? icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final shape = BorderRadius.circular(Radii.container + 4);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surface,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.all(Spacing.x3),
            decoration: BoxDecoration(
              borderRadius: shape,
              border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    if (icon != null) ...[Icon(icon, size: 20, color: scheme.primary), const SizedBox(width: Spacing.x1 + 2)],
                    Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelLarge)),
                    if (selected) Icon(Icons.check_circle, size: 18, color: scheme.primary),
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: text.bodySmall?.copyWith(fontSize: 12.5, height: 1.3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
