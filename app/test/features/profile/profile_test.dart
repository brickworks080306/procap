import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/home_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_connections_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const bilalId = 'b0000000-0000-0000-0000-000000000002';
  const bilal = Profile(
    id: bilalId,
    fullName: 'Bilal Khan',
    city: City.kota,
    companyName: 'Kota Homes',
    skills: ['Plots', 'Home loans'],
    education: 'B.Com',
    experienceYears: 6,
  );

  /// Scrolls to [finder] the way a person would, since long lists build only what is on screen.
  Future<Finder> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    return finder;
  }

  Future<void> typeInto(WidgetTester tester, String label, String text) async =>
      tester.enterText(await scrollTo(tester, find.widgetWithText(TextField, label)), text);

  Future<FakeProfileRepository> openProfileTab(WidgetTester tester, {Profile? mine}) async {
    final profiles = FakeProfileRepository(profileExists: true);
    if (mine != null) profiles.profiles[FakeAuthService.userId] = mine;
    await pumpProCapApp(tester, profiles: profiles);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    return profiles;
  }

  testWidgets('the Profile tab shows the person as others see them, with Edit profile and settings', (tester) async {
    await openProfileTab(tester, mine: bilal.copyAs(FakeAuthService.userId));

    expect(find.text('Bilal Khan'), findsOneWidget);
    expect(find.text('Kota · Kota Homes'), findsOneWidget);
    expect(find.text('6 yr'), findsOneWidget, reason: 'experience shows among the card figures');
    expect(find.text('Studied: B.Com'), findsOneWidget);
    expect(find.text('Plots'), findsOneWidget);
    expect(find.text('Edit profile'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Settings'));
    await tester.pumpAndSettle();
    expect(await scrollTo(tester, find.text('Privacy choices')), findsOneWidget);
    expect(find.text('Appearance'), findsWidgets, reason: 'above Privacy choices');
  });

  testWidgets('the card counts your connections, and tapping Connections opens My network', (tester) async {
    final profiles = FakeProfileRepository(profileExists: true)..figuresToReturn = (posts: 3, answers: 1, connections: 12);
    await pumpProCapApp(tester, profiles: profiles);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('12'), findsOneWidget);
    expect(find.text('Network'), findsNothing, reason: 'renamed, so it is not mistaken for followers');
    await tester.tap(find.text('Connections'));
    await tester.pumpAndSettle();
    expect(find.text('My network'), findsOneWidget);
  });

  testWidgets('editing saves every field and shows the change at once', (tester) async {
    final profiles = await openProfileTab(tester);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await typeInto(tester, 'Your name', 'Asha S. Sharma');
    await typeInto(tester, 'Years in real estate (optional)', '4');
    await typeInto(tester, 'Education (optional)', 'B.A.');
    await typeInto(tester, 'Add a skill', 'Villas');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = profiles.profiles[FakeAuthService.userId]!;
    expect(saved.fullName, 'Asha S. Sharma');
    expect(saved.experienceYears, 4);
    expect(saved.education, 'B.A.');
    expect(saved.skills, ['Villas']);
    expect(find.text('Asha S. Sharma'), findsOneWidget, reason: 'back on the Profile tab with the new name');
    expect(find.text('Profile saved'), findsOneWidget);
  });

  testWidgets('experience cannot be typed above 60 years', (tester) async {
    await openProfileTab(tester);
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    final field = await scrollTo(tester, find.widgetWithText(TextField, 'Years in real estate (optional)'));
    await tester.enterText(field, '6');
    await tester.enterText(field, '61');

    expect(tester.widget<TextField>(field).controller!.text, '6');
  });

  testWidgets('a blank name cannot be saved', (tester) async {
    await openProfileTab(tester);
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Your name'), '  ');
    await tester.pump();

    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
  });

  testWidgets('a skill can be removed, and no more than 10 can be added', (tester) async {
    await openProfileTab(tester, mine: FakeProfileRepository.defaultProfile.withSkills([for (var i = 1; i <= 10; i++) 'Skill $i']));
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    expect(await scrollTo(tester, find.text('You can add up to 10 skills.')), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Add a skill'), findsNothing);

    await tester.tap(await scrollTo(tester, find.byTooltip('Remove Skill 1')));
    await tester.pumpAndSettle();
    expect(find.text('Skill 1'), findsNothing);
    expect(await scrollTo(tester, find.widgetWithText(TextField, 'Add a skill')), findsOneWidget);
  });

  testWidgets("someone else's profile shows their public details and no Edit button", (tester) async {
    final profiles = FakeProfileRepository(profileExists: true);
    profiles.profiles[bilalId] = bilal;
    await pumpProCapApp(tester, profiles: profiles);

    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/home/people/$bilalId');
    await tester.pumpAndSettle();

    expect(find.text('Bilal Khan'), findsOneWidget);
    expect(find.text('Kota · Kota Homes'), findsOneWidget);
    expect(find.text('Edit profile'), findsNothing);
  });

  testWidgets("someone else's profile shows their followers and following, and each opens their list", (tester) async {
    final profiles = FakeProfileRepository(profileExists: true);
    profiles.profiles[bilalId] = bilal;
    final connections = FakeConnectionsRepository()..counts = (followers: 48, following: 12);
    connections.followingList.add(samplePerson('r1', 'Ravi Meena'));
    await pumpProCapApp(tester, profiles: profiles, connections: connections);

    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/home/people/$bilalId');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('48 Followers'), findsOneWidget);
    expect(find.bySemanticsLabel('Edit profile'), findsNothing);

    await tester.tap(find.bySemanticsLabel('12 Following'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena'), findsOneWidget);
  });

  testWidgets('a profile that does not exist says so', (tester) async {
    await pumpProCapApp(tester);

    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/home/people/unknown-id');
    await tester.pumpAndSettle();

    expect(find.text('This profile is not available.'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('profile and edit screens meet the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await openProfileTab(tester, mine: bilal.copyAs(FakeAuthService.userId));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}

extension on Profile {
  Profile copyAs(String id) => Profile(
        id: id,
        fullName: fullName,
        city: city,
        companyName: companyName,
        skills: skills,
        education: education,
        experienceYears: experienceYears,
      );

  Profile withSkills(List<String> newSkills) => Profile(id: id, fullName: fullName, city: city, skills: newSkills);
}
