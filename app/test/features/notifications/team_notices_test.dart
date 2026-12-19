import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/notifications/app_notification.dart';
import 'package:procap/l10n/app_localizations.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  AppNotification notice(String kind) => AppNotification(id: 1, kindCode: kind, createdAt: DateTime.utc(2026, 11, 15));

  test('notices from the ProCap team say what happened, and a rejected RERA check leads to sending it again', () {
    expect(notice('content_removed').text(l10n), contains('We removed something you shared'));
    expect(notice('moderation_warning').text(l10n), contains('Three warnings close your account'));
    expect(notice('verification_approved').text(l10n), contains('You are RERA verified'));
    expect(notice('verification_rejected').text(l10n), contains('Tap to see why'));
    expect(notice('verification_rejected').route, '/profile/verify');
    expect(notice('content_removed').route, isNull);
    expect(notice('contact_request').text(l10n), contains('sent you an offer'));
    expect(notice('contact_request').route, '/chats/company-requests');
  });

  test('a company\'s invite to work with it opens the company\'s page', () {
    final invite = AppNotification(
      id: 2,
      kindCode: 'company_invite',
      createdAt: DateTime.utc(2026, 12, 19),
      actorName: 'Ravi',
      subjectId: 'c1',
    );
    expect(invite.text(l10n), 'Ravi invited you to work with their company. Tap to see it');
    expect(invite.route, '/home/companies/c1');
  });

  test('a kind the app does not know yet shows a general line', () {
    expect(notice('badge_earned').text(l10n), 'You have a new update');
  });
}
