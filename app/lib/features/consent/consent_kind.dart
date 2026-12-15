import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Version of the privacy notice people agree to; stored with every choice. Change it when the notice text changes.
const consentNoticeVersion = '2026-12-10';

/// The consent choices from the PRD's data table. [code] matches consents.kind in the database.
enum ConsentKind {
  core('core', Icons.person_outline),
  personalisedFeed('personalised_feed', Icons.tune_outlined),
  adTargeting('ad_targeting', Icons.campaign_outlined),
  location('location', Icons.place_outlined),
  chatAnalysis('chat_analysis', Icons.forum_outlined),
  recruiterVisibility('recruiter_visibility', Icons.work_outline),
  publicWebProfile('public_web_profile', Icons.public),
  visitNames('visit_names', Icons.visibility_outlined);

  const ConsentKind(this.code, this.icon);

  final String code;
  final IconData icon;

  /// Everything except [core], which is needed to use the app at all.
  static final optional = values.where((kind) => kind != core).toList();

  String title(AppLocalizations l10n) => switch (this) {
        ConsentKind.core => l10n.consentCoreTitle,
        ConsentKind.personalisedFeed => l10n.consentPersonalisedFeedTitle,
        ConsentKind.adTargeting => l10n.consentAdTargetingTitle,
        ConsentKind.location => l10n.consentLocationTitle,
        ConsentKind.chatAnalysis => l10n.consentChatAnalysisTitle,
        ConsentKind.recruiterVisibility => l10n.consentRecruiterVisibilityTitle,
        ConsentKind.publicWebProfile => l10n.showOnWebTitle,
        ConsentKind.visitNames => l10n.consentVisitNamesTitle,
      };

  String detail(AppLocalizations l10n) => switch (this) {
        ConsentKind.core => l10n.consentCoreDetail,
        ConsentKind.personalisedFeed => l10n.consentPersonalisedFeedDetail,
        ConsentKind.adTargeting => l10n.consentAdTargetingDetail,
        ConsentKind.location => l10n.consentLocationDetail,
        ConsentKind.chatAnalysis => l10n.consentChatAnalysisDetail,
        ConsentKind.recruiterVisibility => l10n.consentRecruiterVisibilityDetail,
        ConsentKind.publicWebProfile => l10n.showOnWebDetail,
        ConsentKind.visitNames => l10n.consentVisitNamesDetail,
      };
}
