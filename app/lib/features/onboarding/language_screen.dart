import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/procap_wordmark.dart';

/// The very first screen: the person picks Hindi or English. Each option is written in its own language,
/// and the heading appears in both, because the app does not yet know which one the person reads.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  // Shown before any language is chosen, so both versions are needed here rather than in the translation files.
  static const _headingHindi = 'अपनी भाषा चुनें';
  static const _headingEnglish = 'Choose your language';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            const SizedBox(height: Spacing.x4),
            const ProcapWordmark(),
            const SizedBox(height: Spacing.x8),
            Text(_headingHindi, style: textTheme.headlineSmall),
            Text(_headingEnglish, style: textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: Spacing.x8),
            for (final language in [AppLanguage.hindi, AppLanguage.english]) ...[
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(72),
                  textStyle: textTheme.headlineSmall,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.container)),
                ),
                onPressed: () => ref.read(languageProvider.notifier).choose(language),
                child: Text(language.nativeName),
              ),
              const SizedBox(height: Spacing.x4),
            ],
          ],
        ),
      ),
    );
  }
}
