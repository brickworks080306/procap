import 'package:procap/features/network/team_repository.dart';

import 'fake_auth_service.dart';

/// The team tree in memory, for tests. Shows every link; which ones the reader may see is the server's job, tested
/// in supabase/tests/database/team_tree.test.sql.
class FakeTeamRepository implements TeamRepository {
  /// Names of the people in [links].
  final Map<String, String> names = {};

  /// Links as (leader, member); [accepted] false while the invite waits.
  final List<({String leader, String member, bool accepted})> links = [];

  TeamVisibility visibility = TeamVisibility.followers;

  /// Thrown by [invite], like the server below Silver.
  Object? inviteError;

  static const _me = FakeAuthService.userId;

  TeamPerson _person(String id) =>
      TeamPerson(id: id, fullName: names[id] ?? id, leadsTeam: links.any((link) => link.leader == id && link.accepted));

  @override
  Future<List<TeamPerson>> leaders(String personId) async {
    final chain = <TeamPerson>[];
    for (var id = personId;;) {
      final up = links.where((link) => link.member == id && link.accepted).firstOrNull;
      if (up == null) return chain.reversed.toList();
      chain.add(_person(up.leader));
      id = up.leader;
    }
  }

  @override
  Future<List<TeamPerson>> members(String personId, {TeamPerson? after}) async =>
      [for (final link in links) if (link.leader == personId && link.accepted) _person(link.member)];

  @override
  Future<List<TeamPerson>> invites({TeamPerson? after}) async =>
      [for (final link in links) if (link.member == _me && !link.accepted) _person(link.leader)];

  @override
  Future<void> invite(String personId) async {
    if (inviteError case final error?) throw error;
    links.add((leader: _me, member: personId, accepted: false));
  }

  @override
  Future<void> accept(String leaderId) async {
    links.removeWhere((link) => link.member == _me);
    links.add((leader: leaderId, member: _me, accepted: true));
  }

  @override
  Future<void> endLink({required String leaderId, required String memberId}) async =>
      links.removeWhere((link) => link.leader == leaderId && link.member == memberId);

  @override
  Future<TeamLink> linkWith(String personId) async {
    for (final link in links) {
      if (link.leader == _me && link.member == personId) return link.accepted ? TeamLink.myMember : TeamLink.inviteSent;
      if (link.leader == personId && link.member == _me) return link.accepted ? TeamLink.myLeader : TeamLink.invitedMe;
    }
    return TeamLink.none;
  }

  @override
  Future<TeamVisibility> myVisibility() async => visibility;

  @override
  Future<void> setVisibility(TeamVisibility visibility) async => this.visibility = visibility;
}
