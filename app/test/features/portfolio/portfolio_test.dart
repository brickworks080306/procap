import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/portfolio/portfolio_repository.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';
import 'package:procap/features/profile/profile_screen.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_portfolio_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Finder profileList() => find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first;

  Future<void> openMyProfile(WidgetTester tester, FakePortfolioRepository portfolio) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, portfolio: portfolio);
    await openFeed(tester);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Achievements'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Add to portfolio'), 200, scrollable: profileList());
    await tester.pumpAndSettle();
  }

  testWidgets('a person adds a project to their portfolio, and can remove it with Undo', (tester) async {
    final portfolio = FakePortfolioRepository(me: FakeAuthService.userId);
    await openMyProfile(tester, portfolio);

    await tester.tap(find.text('Add to portfolio'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Shree Enclave');
    await tester.enterText(find.widgetWithText(TextField, 'Year (optional)'), '2025');
    await tester.enterText(find.widgetWithText(TextField, 'A line about it (optional)'), 'Sold 40 plots');
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Add to portfolio')));
    await tester.pumpAndSettle();

    expect(find.text('Shree Enclave'), findsOneWidget);
    expect(find.text('2025 · Sold 40 plots'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Shree Enclave'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Shree Enclave'), findsOneWidget);
  });

  testWidgets('a year that is not real is refused with what to do', (tester) async {
    await openMyProfile(tester, FakePortfolioRepository(me: FakeAuthService.userId));

    await tester.tap(find.text('Add to portfolio'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Top seller');
    await tester.enterText(find.widgetWithText(TextField, 'Year (optional)'), '1800');
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Add to portfolio')));
    await tester.pumpAndSettle();

    expect(find.text('Add a name, and a year like 2024 if you give one.'), findsOneWidget);
  });

  testWidgets('someone else\'s portfolio shows on their profile, without Add or Remove', (tester) async {
    const ravi = 'b0000000-0000-0000-0000-000000000002';
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      profiles: FakeProfileRepository(profileExists: true)
        ..profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur),
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]),
      portfolio: FakePortfolioRepository(items: {
        ravi: [
          PortfolioItem(id: 'i1', kind: PortfolioKind.achievement, title: 'Top seller, Jaipur', year: 2026, createdAt: DateTime.utc(2026)),
        ],
      }),
    );
    await openFeed(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Achievements'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Top seller, Jaipur'), 200, scrollable: find.byType(Scrollable).last);

    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('Add to portfolio'), findsNothing);
    expect(find.byTooltip('Remove'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the portfolio and its add sheet meet the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final portfolio = FakePortfolioRepository(me: FakeAuthService.userId);
      await portfolio.add(kind: PortfolioKind.project, title: 'Shree Enclave', year: 2025);
      await openMyProfile(tester, portfolio);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Add to portfolio'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
