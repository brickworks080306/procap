import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/network/team_repository.dart';
import 'package:procap/features/network/team_section.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_team_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const me = FakeAuthService.userId;
  const ravi = 'b0000000-0000-0000-0000-000000000002';

  FakeTeamRepository myTeam() => FakeTeamRepository()
    ..names.addAll({'top': 'Top Leader', 'mid': 'Mid Leader', 'kiran': 'Kiran Jain', 'sub': 'Sub Member'})
    ..links.addAll([
      (leader: 'top', member: 'mid', accepted: true),
      (leader: 'mid', member: me, accepted: true),
      (leader: me, member: 'kiran', accepted: true),
      (leader: 'kiran', member: 'sub', accepted: true),
    ]);

  Future<void> openMyTeam(WidgetTester tester, FakeTeamRepository team) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, team: team);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  Finder inTeam(String text) => find.descendant(of: find.byType(TeamSection), matching: find.text(text));

  testWidgets('my Team tab shows who I am under, from the top, and who is under me', (tester) async {
    await openMyTeam(tester, myTeam());
    await scrollTo(tester, inTeam('Kiran Jain'));

    final top = tester.getTopLeft(inTeam('Top Leader'));
    final mid = tester.getTopLeft(inTeam('Mid Leader'));
    final mine = tester.getTopLeft(inTeam('Asha Sharma'));
    final kiran = tester.getTopLeft(inTeam('Kiran Jain'));
    // The chain runs straight down to me; my team steps in under me.
    expect([top.dy < mid.dy, mid.dy < mine.dy, mine.dy < kiran.dy], [true, true, true]);
    expect([top.dx == mid.dx, mid.dx == mine.dx, mine.dx < kiran.dx], [true, true, true]);
    expect(inTeam('Your leader'), findsOneWidget);
    expect(inTeam('You'), findsOneWidget);

    // Kiran's own team opens in place.
    expect(inTeam('Sub Member'), findsNothing);
    await tester.tap(find.descendant(of: find.byType(TeamSection), matching: find.text('Show team')));
    await tester.pumpAndSettle();
    expect(inTeam('Sub Member'), findsOneWidget);
  });

  testWidgets('I choose who sees my team', (tester) async {
    final team = myTeam();
    await openMyTeam(tester, team);

    // A chip with the current choice opens the list, like WhatsApp's privacy settings.
    await tester.tap(inTeam('Followers'));
    await tester.pumpAndSettle();
    expect(find.text('People who follow you'), findsOneWidget);
    await tester.tap(find.text('Only me'));
    await tester.pumpAndSettle();
    expect(team.visibility, TeamVisibility.onlyMe);
    expect(inTeam('Only me'), findsOneWidget);

    await tester.tap(inTeam('Only me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Everyone'));
    await tester.pumpAndSettle();
    expect(team.visibility, TeamVisibility.everyone);
  });

  testWidgets('Remove takes a member out after its Undo bar closes; Undo keeps them', (tester) async {
    final team = myTeam();
    await openMyTeam(tester, team);
    await scrollTo(tester, inTeam('Kiran Jain'));

    Future<void> removeKiran() async {
      await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Kiran Jain'), matching: find.byTooltip('More')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from team'));
      await tester.pumpAndSettle();
    }

    await removeKiran();
    expect(inTeam('Kiran Jain'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(inTeam('Kiran Jain'), findsOneWidget);
    expect(team.links.where((link) => link.member == 'kiran'), isNotEmpty);

    await removeKiran();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(team.links.where((link) => link.member == 'kiran'), isEmpty);
  });

  testWidgets('an invite shows on my Team tab; Accept puts me in that team', (tester) async {
    final team = FakeTeamRepository()
      ..names['mid'] = 'Mid Leader'
      ..links.add((leader: 'mid', member: me, accepted: false));
    await openMyTeam(tester, team);

    expect(find.descendant(of: find.byType(TeamSection), matching: find.textContaining('wants you in their team', findRichText: true)), findsOneWidget);
    await scrollTo(tester, find.widgetWithText(FilledButton, 'Accept'));
    await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
    await tester.pumpAndSettle();
    expect(team.links, [(leader: 'mid', member: me, accepted: true)]);
    expect(inTeam('Your leader'), findsOneWidget);
  });

  testWidgets('with no team yet, my Team tab says how to start one', (tester) async {
    await openMyTeam(tester, FakeTeamRepository());

    expect(inTeam("No team yet. Open someone's profile and tap Add to team."), findsOneWidget);
  });

  Future<void> openRavi(WidgetTester tester, FakeTeamRepository team) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      team: team,
      profiles: FakeProfileRepository(profileExists: true)..profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur),
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]),
    );
    await openFeed(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Add to team'));
  }

  testWidgets('Add to team on someone\'s profile sends an invite; tapping again takes it back', (tester) async {
    final team = FakeTeamRepository();
    await openRavi(tester, team);

    await tester.tap(find.text('Add to team'));
    await tester.pumpAndSettle();
    expect(team.links, [(leader: me, member: ravi, accepted: false)]);
    await tester.tap(find.text('Invite sent'));
    await tester.pumpAndSettle();
    expect(team.links, isEmpty);
  });
}
