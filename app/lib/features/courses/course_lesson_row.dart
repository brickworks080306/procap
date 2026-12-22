import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// "1:05" for a lesson's length.
String lessonLength(Duration length) =>
    '${length.inMinutes}:${(length.inSeconds % 60).toString().padLeft(2, '0')}';

/// One lesson on the Create a course form: its number, how long its video is, its name, and Remove.
class CourseLessonRow extends StatelessWidget {
  const CourseLessonRow({
    super.key,
    required this.number,
    required this.title,
    required this.length,
    required this.enabled,
    required this.onChanged,
    required this.onRemove,
  });

  final int number;
  final TextEditingController title;
  final Duration length;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.x3),
      child: Row(
        spacing: Spacing.x3,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: procapNavy, borderRadius: BorderRadius.circular(Radii.card)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_circle_outline, color: procapAmber, size: 22),
                Text(lessonLength(length), style: const TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: TextField(
              controller: title,
              enabled: enabled,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.courseLessonName(number), counterText: ''),
              onChanged: (_) => onChanged(),
            ),
          ),
          IconButton(
            tooltip: l10n.courseRemoveLesson,
            onPressed: enabled ? onRemove : null,
            icon: Icon(Icons.delete_outline, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
