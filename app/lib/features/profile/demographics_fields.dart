import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'demographics_repository.dart';

/// The optional age range and gender questions, with the reason they are asked. Tapping a chosen answer again clears
/// it. Used at signup and under Privacy choices.
class DemographicsFields extends StatelessWidget {
  const DemographicsFields({super.key, required this.answers, required this.onChanged});

  final Demographics answers;
  final ValueChanged<Demographics> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ageLabels = {
      AgeRange.from18To24: '18–24',
      AgeRange.from25To34: '25–34',
      AgeRange.from35To44: '35–44',
      AgeRange.from45To54: '45–54',
      AgeRange.from55: '55+',
    };
    final genderLabels = {Gender.woman: l10n.genderWoman, Gender.man: l10n.genderMan, Gender.other: l10n.genderOther};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.demographicsTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: Spacing.x1),
        Text(l10n.demographicsReason,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: Spacing.x3),
        Text(l10n.ageRangeLabel, style: theme.textTheme.labelLarge),
        _Choices(
          labels: ageLabels,
          selected: answers.ageRange,
          onSelected: (range) => onChanged(Demographics(ageRange: range, gender: answers.gender)),
        ),
        const SizedBox(height: Spacing.x2),
        Text(l10n.genderLabel, style: theme.textTheme.labelLarge),
        _Choices(
          labels: genderLabels,
          selected: answers.gender,
          onSelected: (gender) => onChanged(Demographics(ageRange: answers.ageRange, gender: gender)),
        ),
      ],
    );
  }
}

/// One question's answers as chips; tapping the chosen one again clears it (null).
class _Choices<T> extends StatelessWidget {
  const _Choices({required this.labels, required this.selected, required this.onSelected});

  final Map<T, String> labels;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Spacing.x2,
        runSpacing: Spacing.x2,
        children: [
          for (final MapEntry(key: value, value: label) in labels.entries)
            ChoiceChip(
              label: Text(label),
              selected: selected == value,
              onSelected: (chosen) => onSelected(chosen ? value : null),
            ),
        ],
      );
}
