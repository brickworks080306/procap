import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final teamRepositoryProvider = Provider<TeamRepository>((ref) => TeamRepository(Supabase.instance.client));

/// Team members and invites per page; matches team_members() and my_team_invites() in the database.
const teamPageSize = 20;

/// Who sees a person's team; [code] matches team_settings.visibility. Followers unless they choose.
enum TeamVisibility {
  onlyMe('only_me'),
  followers('followers'),
  everyone('everyone');

  const TeamVisibility(this.code);

  final String code;

  static TeamVisibility fromCode(String code) => values.firstWhere((visibility) => visibility.code == code);
}

/// How the reader is linked to someone in the team tree.
enum TeamLink { none, inviteSent, invitedMe, myMember, myLeader }

/// Someone in a team tree, or someone inviting the reader into their team.
class TeamPerson {
  const TeamPerson({required this.id, required this.fullName, this.photoPath, this.since, this.leadsTeam = false});

  final String id;
  final String fullName;
  final String? photoPath;

  /// When they were added or invited; the cursor for the next page.
  final DateTime? since;

  /// Whether a team the reader may see continues under them.
  final bool leadsTeam;

  factory TeamPerson.fromRow(Map<String, dynamic> row) => TeamPerson(
        id: row['person_id'] as String,
        fullName: row['full_name'] as String,
        photoPath: row['avatar_path'] as String?,
        since: switch (row['since']) { final String since => DateTime.parse(since), _ => null },
        leadsTeam: row['leads_team'] as bool? ?? false,
      );
}

/// The team tree: who someone is under and who is under them, invites, and who sees it. The server decides what the
/// reader may see and refuses what they may not do.
class TeamRepository {
  TeamRepository(this._client);

  final SupabaseClient _client;

  String get _me => _client.auth.currentUser!.id;

  /// The people above [personId], from the top down.
  Future<List<TeamPerson>> leaders(String personId) async {
    final rows = await _client.rpc<List<dynamic>>('team_leaders', params: {'person': personId});
    return [for (final row in rows) TeamPerson.fromRow(row as Map<String, dynamic>)];
  }

  /// The people directly under [personId], newest first, a page after [after].
  Future<List<TeamPerson>> members(String personId, {TeamPerson? after}) async {
    final rows = await _client.rpc<List<dynamic>>('team_members', params: {
      'person': personId,
      'before_at': after?.since?.toIso8601String(),
      'before_id': after?.id,
    });
    return [for (final row in rows) TeamPerson.fromRow(row as Map<String, dynamic>)];
  }

  /// Leaders inviting the reader, newest first, a page after [after].
  Future<List<TeamPerson>> invites({TeamPerson? after}) async {
    final rows = await _client.rpc<List<dynamic>>('my_team_invites', params: {
      'before_at': after?.since?.toIso8601String(),
      'before_id': after?.id,
    });
    return [for (final row in rows) TeamPerson.fromRow(row as Map<String, dynamic>)];
  }

  Future<void> invite(String personId) => _client.rpc<void>('invite_to_team', params: {'person': personId});

  Future<void> accept(String leaderId) => _client.rpc<void>('accept_team_invite', params: {'leader': leaderId});

  /// Declines or takes back an invite, leaves a team, or removes a member.
  Future<void> endLink({required String leaderId, required String memberId}) =>
      _client.from('team_links').delete().eq('leader_id', leaderId).eq('member_id', memberId);

  Future<TeamLink> linkWith(String personId) async {
    final me = _me;
    final row = await _client
        .from('team_links')
        .select('leader_id, accepted_at')
        .or('and(leader_id.eq.$me,member_id.eq.$personId),and(leader_id.eq.$personId,member_id.eq.$me)')
        .maybeSingle();
    if (row == null) return TeamLink.none;
    final iLead = row['leader_id'] == me;
    if (row['accepted_at'] == null) return iLead ? TeamLink.inviteSent : TeamLink.invitedMe;
    return iLead ? TeamLink.myMember : TeamLink.myLeader;
  }

  Future<TeamVisibility> myVisibility() async {
    final row = await _client.from('team_settings').select('visibility').maybeSingle();
    return row == null ? TeamVisibility.followers : TeamVisibility.fromCode(row['visibility'] as String);
  }

  Future<void> setVisibility(TeamVisibility visibility) =>
      _client.rpc<void>('set_team_visibility', params: {'choice': visibility.code});
}
