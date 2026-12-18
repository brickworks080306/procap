import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/features/profile/city.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:procap/core/photo_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_image_picker.dart';
import '../../support/fake_invite_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Finder onTabBar(String label) => navButton(label);
  FilledButton continueButton(WidgetTester tester) => tester.widget<FilledButton>(find.byType(FilledButton));

  Future<FakeProfileRepository> pumpNewPerson(WidgetTester tester) async =>
      (await pumpProCapApp(tester, profiles: FakeProfileRepository())).profiles;

  Future<void> fillIn(WidgetTester tester, {String name = 'Asha Sharma', String company = '', bool adult = true}) async {
    await tester.enterText(find.widgetWithText(TextField, 'Your name'), name);
    await tester.tap(find.text('Your city'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jaipur').last);
    await tester.pumpAndSettle();
    if (company.isNotEmpty) await tester.enterText(find.widgetWithText(TextField, 'Company you work with (optional)'), company);
    if (adult) await tester.tap(find.text('I am 18 years or older'));
    await tester.pumpAndSettle();
  }

  group('language', () {
    testWidgets('the first screen asks for a language, in both Hindi and English', (tester) async {
      await pumpProCapApp(tester, savedSettings: {}, auth: FakeAuthService());

      expect(find.text('अपनी भाषा चुनें'), findsOneWidget);
      expect(find.text('Choose your language'), findsOneWidget);
      expect(find.text('हिन्दी'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
    });

    testWidgets('choosing a language moves on to sign-in and is remembered', (tester) async {
      await pumpProCapApp(tester, savedSettings: {}, auth: FakeAuthService());

      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();

      expect(find.text('ProCap में लॉग इन करें'), findsOneWidget, reason: 'the sign-in screen is now in Hindi');
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).locale, const Locale('hi'));
      expect((await SharedPreferences.getInstance()).getString('language'), 'hi');
    });
  });

  group('onboarding', () {
    testWidgets('a signed-in person without a profile is asked about themselves', (tester) async {
      await pumpNewPerson(tester);

      expect(find.text('Tell us about you'), findsOneWidget);
      expect(find.byType(ProcapDock), findsNothing);
    });

    testWidgets('Continue needs a name, a city and the 18+ confirmation', (tester) async {
      await pumpNewPerson(tester);

      expect(continueButton(tester).onPressed, isNull);
      await fillIn(tester, adult: false);
      expect(continueButton(tester).onPressed, isNull, reason: 'the 18+ box is not ticked');
      await tester.tap(find.text('I am 18 years or older'));
      await tester.pump();
      expect(continueButton(tester).onPressed, isNotNull);
      await tester.enterText(find.widgetWithText(TextField, 'Your name'), '   ');
      await tester.pump();
      expect(continueButton(tester).onPressed, isNull, reason: 'a name of only spaces is not a name');
    });

    testWidgets('saving creates the profile with what was filled in and opens Home', (tester) async {
      final profiles = await pumpNewPerson(tester);

      await fillIn(tester, name: '  Asha Sharma ', company: 'Shyam Developers');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      final created = profiles.createdProfile!;
      expect(created.fullName, 'Asha Sharma');
      expect(created.city, City.jaipur);
      expect(created.companyName, 'Shyam Developers');
      expect(created.photoPath, isNull);
      expect(created.preferredLanguage, 'en');
      expect(created.confirmedAdult, isTrue);
      expect(onTabBar('Home'), findsOneWidget);
    });

    testWidgets('finishing setup records who invited the person (from the install link)', (tester) async {
      final invites = FakeInviteRepository();
      await pumpProCapApp(tester, profiles: FakeProfileRepository(), invites: invites);

      await fillIn(tester);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(invites.recordCalls, 1);
    });

    testWidgets('a chosen photo is resized, uploaded and saved with the profile', (tester) async {
      final realPicker = ImagePickerPlatform.instance;
      final picker = FakeImagePicker(photo: samplePhoto);
      ImagePickerPlatform.instance = picker;
      addTearDown(() => ImagePickerPlatform.instance = realPicker);
      final profiles = await pumpNewPerson(tester);

      await tester.tap(find.text('Add photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload from gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Change photo'), findsOneWidget);
      await fillIn(tester);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(picker.lastSource, ImageSource.gallery);
      expect(picker.lastOptions?.maxWidth, 512);
      expect(profiles.uploadedPhoto, samplePhoto);
      expect(profiles.createdProfile!.photoPath, '${FakeAuthService.userId}/avatar');
    });

    testWidgets('a blank company is saved as no company', (tester) async {
      final profiles = await pumpNewPerson(tester);

      await fillIn(tester);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(profiles.createdProfile!.companyName, isNull);
    });

    testWidgets('a failed save shows what to do and keeps what was typed', (tester) async {
      final profiles = await pumpNewPerson(tester);
      profiles.createError = AuthRetryableFetchException(message: 'offline');

      await fillIn(tester);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
      expect(find.text('Asha Sharma'), findsOneWidget);
      expect(find.byType(ProcapDock), findsNothing);
    });
  });

  group('starting the app', () {
    testWidgets('after onboarding once, later starts open Home without asking the server', (tester) async {
      final profiles = await pumpNewPerson(tester);
      await fillIn(tester);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      final remembered = (await SharedPreferences.getInstance()).getString('setup_v2_complete_for_user');
      expect(remembered, FakeAuthService.userId);

      final restartProfiles = FakeProfileRepository();
      await pumpProCapApp(tester, savedSettings: {...finishedSetupSettings, 'setup_v2_complete_for_user': remembered!}, profiles: restartProfiles);

      expect(onTabBar('Home'), findsOneWidget);
      expect(restartProfiles.hasProfileCalls, 0);
      expect(profiles.hasProfileCalls, 1);
    });

    testWidgets('if the profile check keeps failing, the person can try again', (tester) async {
      final profiles = FakeProfileRepository(profileExists: true)..hasProfileError = AuthRetryableFetchException(message: 'offline');
      await pumpProCapApp(tester, profiles: profiles);

      expect(find.text('We could not load your profile.'), findsOneWidget);
      profiles.hasProfileError = null; // the connection is back
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(onTabBar('Home'), findsOneWidget);
    });
  });

  group('accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('language and onboarding screens meet the guidelines in ${brightness.name} mode', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await pumpProCapApp(tester, savedSettings: {}, auth: FakeAuthService());
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await pumpNewPerson(tester);
        await fillIn(tester);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  });

  group('photo type', () {
    test('recognises JPEG, PNG and WebP from their first bytes', () {
      expect(photoContentType(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
      expect(photoContentType(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A])), 'image/png');
      expect(
        photoContentType(Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50])),
        'image/webp',
      );
    });

    test('rejects anything else, including empty and truncated files', () {
      expect(photoContentType(Uint8List(0)), isNull);
      expect(photoContentType(Uint8List.fromList([0xFF, 0xD8])), isNull);
      expect(photoContentType(Uint8List.fromList([0x47, 0x49, 0x46, 0x38])), isNull, reason: 'GIF');
      expect(photoContentType(Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x41, 0x56, 0x49, 0x20])), isNull, reason: 'AVI, not WebP');
    });
  });
}
