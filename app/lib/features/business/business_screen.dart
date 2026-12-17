import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../sharing/share_link.dart';
import '../verification/verification_repository.dart';
import 'business_form.dart';
import 'business_repository.dart';

/// Where a company signs in once it is verified.
const companyDashboardUrl = '$publicWebUrl/company';

/// Settings → Business account: a developer company registers itself, then sees where its check stands.
class BusinessScreen extends ConsumerWidget {
  const BusinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final latestRequest = ref.watch(latestBusinessApplicationProvider);
    final latest = latestRequest.value;
    // Only once the latest application is known: one waiting, or approved, cannot be sent again.
    final canApply = latestRequest.hasValue && (latest == null || latest.status == VerificationStatus.rejected);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.businessAccount)),
      body: ListView(
        // Room for the floating bottom bar, so Send is never hidden under it.
        padding: EdgeInsets.fromLTRB(Spacing.x6, Spacing.x6, Spacing.x6, Spacing.x8 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text(l10n.businessIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: Spacing.x6),
          if (!latestRequest.hasValue && latestRequest.hasError) ...[
            Text(friendlyErrorMessage(latestRequest.error!, l10n), style: theme.textTheme.bodyLarge),
            TextButton(onPressed: () => ref.invalidate(latestBusinessApplicationProvider), child: Text(l10n.tryAgain)),
          ] else if (!latestRequest.hasValue)
            const Skeleton(child: SkeletonBox(height: 56)),
          if (latest != null) ...[
            _Status(application: latest),
            const SizedBox(height: Spacing.x6),
          ],
          if (canApply)
            BusinessForm(onSent: () {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.businessSent)));
              ref.invalidate(latestBusinessApplicationProvider);
            }),
        ],
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.application});

  final BusinessApplication application;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final (icon, color, text) = switch (application.status) {
      VerificationStatus.pending => (Icons.hourglass_top, colorScheme.onSurfaceVariant, l10n.businessPending),
      VerificationStatus.approved => (Icons.verified, colorScheme.onSurface, l10n.businessApproved),
      VerificationStatus.rejected => (
          Icons.error_outline,
          colorScheme.error,
          '${l10n.verificationRejected(application.rejectionReason ?? '')} ${l10n.verificationTryAgain}',
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(application.legalName, style: theme.textTheme.titleMedium),
        const SizedBox(height: Spacing.x2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: Spacing.x3),
            Expanded(child: Text(text, style: theme.textTheme.bodyLarge?.copyWith(color: color))),
          ],
        ),
        if (application.status == VerificationStatus.approved) ...[
          const SizedBox(height: Spacing.x3),
          SelectableText(companyDashboardUrl, style: theme.textTheme.titleMedium),
          const SizedBox(height: Spacing.x2),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: companyDashboardUrl));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.linkCopied)));
            },
            icon: const Icon(Icons.copy),
            label: Text(l10n.copyLink),
          ),
        ],
      ],
    );
  }
}

/// Where the person's business account stands, in one plain sentence, for the Settings row.
String businessStatusLine(BusinessApplication? application, AppLocalizations l10n) => switch (application?.status) {
      null => l10n.businessNone,
      VerificationStatus.pending => l10n.businessPending,
      VerificationStatus.approved => application!.legalName,
      VerificationStatus.rejected => l10n.verificationRejected(application?.rejectionReason ?? ''),
    };
