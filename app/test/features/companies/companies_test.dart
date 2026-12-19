import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/companies/companies_repository.dart';
import 'package:procap/features/profile/city.dart';

import '../../support/fake_companies_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const shree = 'c0000000-0000-0000-0000-000000000001';

  FakeCompaniesRepository companies() => FakeCompaniesRepository(
        companies: const [
          Company(id: shree, name: 'Shree Homes', city: City.jaipur, about: 'Plots and villas since 2001', followerCount: 12),
          Company(id: 'c0000000-0000-0000-0000-000000000002', name: 'Kota Builders', city: City.kota),
        ],
        projects: {shree: const [CompanyProject(id: 'p1', name: 'Shree Enclave', locality: 'Ajmer Road')]},
        offers: {
          shree: [
            CompanyOffer(
              id: 'o1',
              kind: OfferKind.incentive,
              title: 'Diwali bonus',
              details: '1% extra on every plot sold',
              startsOn: DateTime(2026, 11, 1),
              endsOn: DateTime(2026, 11, 30),
            ),
          ],
        },
      );

  Future<void> openShreeHomes(WidgetTester tester, FakeCompaniesRepository repository) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, companies: repository);
    await tapInSettings(tester, 'My network');
    await tester.scrollUntilVisible(find.text('Shree Homes'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Companies in your city'), findsOneWidget);
    expect(find.text('Kota Builders'), findsNothing, reason: 'only companies in the reader\'s city');
    await tester.tap(find.text('Shree Homes'));
    await tester.pumpAndSettle();
  }

  testWidgets('a company in my city opens its page, with its projects, and Follow follows it', (tester) async {
    final repository = companies();
    await openShreeHomes(tester, repository);

    expect(find.text('Plots and villas since 2001'), findsOneWidget);
    expect(find.textContaining('12 followers'), findsOneWidget);
    // Projects come after the running offers, below the fold on a small phone.
    await tester.scrollUntilVisible(find.text('Shree Enclave'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Shree Enclave'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Follow'), -200, scrollable: find.byType(Scrollable).last);

    await tester.tap(find.text('Follow'));
    await tester.pumpAndSettle();
    expect(repository.following, {shree});
    expect(find.text('Following'), findsOneWidget);
    expect(find.textContaining('13 followers'), findsOneWidget);

    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    expect(repository.following, isEmpty);
    expect(find.text('Follow'), findsOneWidget);
  });

  testWidgets('a running offer shows on the company page, counts as seen, and I\'m in opts in', (tester) async {
    final repository = companies()..associateStatus[shree] = AssociateStatus.active;
    await openShreeHomes(tester, repository);

    expect(find.text('Offers and targets'), findsOneWidget);
    expect(find.text('Diwali bonus'), findsOneWidget);
    expect(find.textContaining('Incentive · Till'), findsOneWidget);
    expect(repository.viewedOffers, {'o1'});

    await tester.tap(find.text("I'm in"));
    await tester.pumpAndSettle();
    expect(repository.optedIn, {'o1'});
    expect(find.text("You're in"), findsOneWidget);

    await tester.tap(find.text("You're in"));
    await tester.pumpAndSettle();
    expect(repository.optedIn, isEmpty);
  });

  testWidgets('someone not hired sees the offer but cannot opt in, and Work with us asks to join', (tester) async {
    final repository = companies();
    await openShreeHomes(tester, repository);

    expect(find.text('Diwali bonus'), findsOneWidget, reason: 'everyone sees a company\'s offers');
    expect(find.text("I'm in"), findsNothing);
    final locked = find.widgetWithText(OutlinedButton, "Only for this company's associates");
    expect(locked, findsOneWidget);
    expect(tester.widget<OutlinedButton>(locked).onPressed, isNull);

    await tester.tap(find.text('Work with us'));
    await tester.pumpAndSettle();
    expect(repository.associateStatus[shree], AssociateStatus.applied);
    expect(find.text('Request sent'), findsOneWidget);
    expect(find.text('Request sent. The company will reply.'), findsOneWidget);
    expect(find.text("I'm in"), findsNothing, reason: 'a request is not yet a job');
  });

  testWidgets('accepting a company\'s invite makes me an associate who can opt in', (tester) async {
    final repository = companies()..associateStatus[shree] = AssociateStatus.invited;
    await openShreeHomes(tester, repository);

    await tester.tap(find.text('Accept invite'));
    await tester.pumpAndSettle();
    expect(repository.associateStatus[shree], AssociateStatus.active);
    expect(find.text('You work here'), findsOneWidget);
    await tester.tap(find.text("I'm in"));
    await tester.pumpAndSettle();
    expect(repository.optedIn, {'o1'});

    await tester.tap(find.text('You work here'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(repository.associateStatus[shree], AssociateStatus.ended);
    expect(find.text('Work with us'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the company page meets the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await openShreeHomes(tester, companies());

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
