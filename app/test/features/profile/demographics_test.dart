import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/consent/privacy_choices_screen.dart';
import 'package:procap/features/onboarding/onboarding_screen.dart';
import 'package:procap/features/profile/demographics_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_demographics_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  bool chipSelected(WidgetTester tester, String label) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

  // Scrolls the given screen's own list (not a text field's, nor Profile's underneath) until the item is in view.
  Future<void> scrollTo(WidgetTester tester, Finder finder, Type screen) async {
    final list = find
        .descendant(
          of: find.byType(screen),
          matching: find.byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down),
        )
        .first;
    await tester.scrollUntilVisible(finder, 200, scrollable: list);
    await tester.pumpAndSettle();
  }

  Future<void> tapChip(WidgetTester tester, String label, Type screen) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await scrollTo(tester, chip, screen);
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  group('at signup', () {
    Future<FakeDemographicsRepository> pumpNewPerson(WidgetTester tester) async {
      final demographics = FakeDemographicsRepository();
      await pumpProCapApp(tester, profiles: FakeProfileRepository(), demographics: demographics);
      await tester.enterText(find.widgetWithText(TextField, 'Your name'), 'Asha Sharma');
      await tester.tap(find.text('Your city'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jaipur').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('I am 18 years or older'));
      await tester.pumpAndSettle();
      return demographics;
    }

    Future<void> tapContinue(WidgetTester tester) async {
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    testWidgets('age and gender are optional, with the reason shown, and adults\' ranges only', (tester) async {
      await pumpNewPerson(tester);
      await scrollTo(tester, find.widgetWithText(ChoiceChip, 'Other'), OnboardingScreen);

      expect(find.text('Age and gender (optional)'), findsOneWidget);
      expect(find.textContaining('people like you enjoy'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, '18–24'), findsOneWidget);
      expect(find.textContaining('Under'), findsNothing);
    });

    testWidgets('skipping both saves nothing', (tester) async {
      final demographics = await pumpNewPerson(tester);

      await tapContinue(tester);

      expect(demographics.saved, isEmpty);
    });

    testWidgets('chosen answers are saved with the profile; tapping one again clears it', (tester) async {
      final demographics = await pumpNewPerson(tester);

      await tapChip(tester, '25–34', OnboardingScreen);
      await tapChip(tester, 'Female', OnboardingScreen);
      await tapChip(tester, 'Female', OnboardingScreen);
      await tapChip(tester, 'Male', OnboardingScreen);
      await tapContinue(tester);

      expect(demographics.saved.single.ageRange, AgeRange.from25To34);
      expect(demographics.saved.single.gender, Gender.man);
    });
  });

  group('under Privacy choices', () {
    Future<FakeDemographicsRepository> openPrivacyChoices(WidgetTester tester, Demographics current) async {
      final demographics = FakeDemographicsRepository(current: current);
      await pumpProCapApp(tester, demographics: demographics);
      await tapInSettings(tester, 'Privacy choices');
      return demographics;
    }

    testWidgets('shows the saved answers, and a change is saved at once', (tester) async {
      final demographics =
          await openPrivacyChoices(tester, const Demographics(ageRange: AgeRange.from35To44, gender: Gender.woman));

      await scrollTo(tester, find.widgetWithText(ChoiceChip, 'Female'), PrivacyChoicesScreen);
      expect(chipSelected(tester, '35–44'), isTrue);
      expect(chipSelected(tester, 'Female'), isTrue);

      await tapChip(tester, '35–44', PrivacyChoicesScreen);

      expect(demographics.saved.single.ageRange, isNull);
      expect(demographics.saved.single.gender, Gender.woman);
      expect(chipSelected(tester, '35–44'), isFalse);
    });

    testWidgets('if a change cannot be saved, the answer goes back and the person is told', (tester) async {
      final demographics = await openPrivacyChoices(tester, const Demographics());
      demographics.saveError = AuthRetryableFetchException(message: 'offline');

      await tapChip(tester, '45–54', PrivacyChoicesScreen);

      expect(chipSelected(tester, '45–54'), isFalse);
      expect(find.textContaining('Your choice was not saved.'), findsOneWidget);
    });
  });
}
