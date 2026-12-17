import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/features/onboarding/onboarding_screen.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../../support/fake_invite_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const bilalId = 'b0000000-0000-0000-0000-000000000002';
  const bilal = Profile(id: bilalId, fullName: 'Bilal Khan', city: City.kota, shareCode: 'bk3cd4ef');

  testWidgets('an invite link opened before setup is kept for setup to record, and setup carries on', (tester) async {
    final invites = FakeInviteRepository();
    await pumpProCapApp(tester, profiles: FakeProfileRepository(), invites: invites);
    expect(find.byType(OnboardingScreen), findsOneWidget);

    GoRouter.of(tester.element(find.byType(OnboardingScreen))).go('/u/bk3cd4ef');
    await tester.pumpAndSettle();

    expect(invites.rememberedLinks, contains('bk3cd4ef'));
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets("an invite link opened after setup shows that person's profile, and is not kept", (tester) async {
    final profiles = FakeProfileRepository(profileExists: true);
    profiles.profiles[bilalId] = bilal;
    final invites = FakeInviteRepository(people: {'bk3cd4ef': bilalId});
    await pumpProCapApp(tester, profiles: profiles, invites: invites);

    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/u/bk3cd4ef');
    await tester.pumpAndSettle();

    expect(find.text('Bilal Khan'), findsOneWidget);
    expect(invites.rememberedLinks, isEmpty);
  });

  testWidgets('an invite link to no one says the profile is not available', (tester) async {
    await pumpProCapApp(tester, invites: FakeInviteRepository());

    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/u/zz3cd4ef');
    await tester.pumpAndSettle();

    expect(find.text('This profile is not available.'), findsOneWidget);
  });
}
