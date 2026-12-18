import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/features/consent/consent_kind.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_consent_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const coreTitle = 'I agree to ProCap keeping my profile and activity to run the app';
  FilledButton continueButton(WidgetTester tester) => tester.widget<FilledButton>(find.byType(FilledButton));

  Future<FakeConsentRepository> pumpBeforeConsent(WidgetTester tester) async =>
      (await pumpProCapApp(tester, consents: FakeConsentRepository(), profiles: FakeProfileRepository())).consents;

  Future<void> tapOnScreen(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(find.text(text), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  group('consent screen', () {
    testWidgets('comes before the profile form: no profile data is asked for until the person agrees', (tester) async {
      await pumpBeforeConsent(tester);

      expect(find.text('Your privacy'), findsOneWidget);
      expect(find.text('Tell us about you'), findsNothing);
    });

    testWidgets('every optional choice starts off, and Continue needs the core agreement', (tester) async {
      // Tall enough that the list builds every switch at once, so they can be counted.
      tester.view.physicalSize = const Size(1080, 8000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await pumpBeforeConsent(tester);

      final switches = tester.widgetList<SwitchListTile>(find.byType(SwitchListTile, skipOffstage: false));
      expect(switches, hasLength(ConsentKind.optional.length));
      expect(switches.every((tile) => !tile.value), isTrue, reason: 'no pre-ticked consent');
      expect(continueButton(tester).onPressed, isNull);

      await tapOnScreen(tester, coreTitle);
      expect(continueButton(tester).onPressed, isNotNull);
    });

    testWidgets('saving records the core agreement and each choice, then asks for the profile', (tester) async {
      final consents = await pumpBeforeConsent(tester);

      await tapOnScreen(tester, coreTitle);
      await tapOnScreen(tester, 'Show me posts I will like');
      await tapOnScreen(tester, 'Let companies find me for work');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(consents.recorded, [
        {
          ConsentKind.core: true,
          ConsentKind.personalisedFeed: true,
          ConsentKind.adTargeting: false,
          ConsentKind.location: false,
          ConsentKind.chatAnalysis: false,
          ConsentKind.recruiterVisibility: true,
          ConsentKind.publicWebProfile: false,
          ConsentKind.visitNames: false,
        },
      ]);
      expect(find.text('Tell us about you'), findsOneWidget);
    });

    testWidgets('a failed save shows what to do and keeps the person on the consent screen', (tester) async {
      final consents = await pumpBeforeConsent(tester);
      consents.recordError = AuthRetryableFetchException(message: 'offline');

      await tapOnScreen(tester, coreTitle);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
      expect(find.text('Your privacy', skipOffstage: false), findsOneWidget);
      expect(find.text('Tell us about you'), findsNothing);
    });
  });

  group('privacy choices in Profile', () {
    Future<FakeConsentRepository> openPrivacyChoices(WidgetTester tester, Map<ConsentKind, bool> current) async {
      // A tall phone, so the whole list of choices is on screen at once.
      tester.view.physicalSize = const Size(1080, 4800);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final consents = (await pumpProCapApp(tester, consents: FakeConsentRepository(current: current))).consents;
      await tapInSettings(tester, 'Privacy choices');
      return consents;
    }

    bool switchValue(WidgetTester tester, String title) =>
        tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title)).value;

    testWidgets('shows the current choices, over the tabs like the rest of Profile', (tester) async {
      await openPrivacyChoices(tester, {ConsentKind.core: true, ConsentKind.location: true});

      expect(switchValue(tester, 'Show my area to my connections'), isTrue);
      expect(switchValue(tester, 'Show me posts I will like'), isFalse);
      expect(find.byType(ProcapDock).hitTestable(), findsNothing);
    });

    testWidgets('the public web profile is off until turned on, and turning it on is saved as a consent', (tester) async {
      final consents = await openPrivacyChoices(tester, {ConsentKind.core: true});

      await tester.scrollUntilVisible(find.text('Show my profile on the web'), 200, scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(find.text('Show my profile on the web'));
      await tester.pumpAndSettle();
      expect(switchValue(tester, 'Show my profile on the web'), isFalse);
      await tester.tap(find.text('Show my profile on the web'));
      await tester.pumpAndSettle();

      expect(consents.recorded, [{ConsentKind.publicWebProfile: true}]);
    });

    testWidgets('changing a choice saves just that choice at once', (tester) async {
      final consents = await openPrivacyChoices(tester, {ConsentKind.core: true, ConsentKind.location: true});

      await tester.tap(find.text('Show my area to my connections'));
      await tester.pumpAndSettle();

      expect(consents.recorded, [{ConsentKind.location: false}]);
      expect(switchValue(tester, 'Show my area to my connections'), isFalse);
    });

    testWidgets('if a change cannot be saved, the switch goes back and the person is told', (tester) async {
      final consents = await openPrivacyChoices(tester, {ConsentKind.core: true});
      consents.recordError = AuthRetryableFetchException(message: 'offline');

      await tester.tap(find.text('Show me posts I will like'));
      await tester.pumpAndSettle();

      expect(switchValue(tester, 'Show me posts I will like'), isFalse);
      expect(find.textContaining('Your choice was not saved.'), findsOneWidget);
    });
  });

  group('accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('consent screens meet the guidelines in ${brightness.name} mode', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await pumpBeforeConsent(tester);
        await tapOnScreen(tester, coreTitle);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  });
}
