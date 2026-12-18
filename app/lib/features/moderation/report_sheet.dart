import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'report_reason.dart';
import 'report_repository.dart';
import '../../core/widgets/app_sheet.dart';

/// Asks why, like Facebook's report flow, then sends the report and thanks the person.
Future<void> showReportSheet(BuildContext context, WidgetRef ref, ReportSubject subject, String subjectId) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final repository = ref.read(reportRepositoryProvider);
  final reason = await showAppSheet<ReportReason>(
    context: context,
    showDragHandle: true,
    // Sized to its reasons instead of the default 9/16 of the screen, which cuts them off on small phones;
    // scrolls when large text makes them taller than the screen.
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x2),
              child: Text(
                switch (subject) {
                  ReportSubject.post => l10n.reportPost,
                  ReportSubject.comment => l10n.reportComment,
                  ReportSubject.message => l10n.reportMessage,
                },
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
              child: Text(l10n.reportWhy, style: Theme.of(context).textTheme.bodyLarge),
            ),
            for (final reason in ReportReason.values)
              ListTile(
                leading: Icon(reason.icon),
                title: Text(reason.label(l10n)),
                onTap: () => Navigator.pop(context, reason),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason == null) return;
  try {
    await repository.report(subject, subjectId, reason);
    messenger.showSnackBar(SnackBar(content: Text(l10n.reportSent)));
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
  }
}
