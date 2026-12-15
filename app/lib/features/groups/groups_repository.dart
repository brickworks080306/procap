import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'community_group.dart';
import '../../core/time_cursor.dart';
import '../../core/ignore_duplicate.dart';

final groupsRepositoryProvider = Provider<GroupsRepository>((ref) => GroupsRepository(Supabase.instance.client));

/// Threads and replies per page.
const groupsPageSize = 20;

/// Groups, threads and replies. Joining, leaving, creating groups and admin removals go through server functions.
class GroupsRepository {
  GroupsRepository(this._client);

  final SupabaseClient _client;

  CommunityGroup _group(Map<String, dynamic> row) =>
      CommunityGroup.fromRow(row, coverUrl: _client.storage.from('community-covers').getPublicUrl);

  /// The groups the reader is in, newest joined first. ponytail: capped at 50 instead of paged; page it if people
  /// join more groups than that.
  Future<List<CommunityGroup>> myGroups(String myId) async {
    final rows = await _client
        .from('community_group_members')
        .select('group:community_groups!inner(${CommunityGroup.columns})')
        .eq('user_id', myId)
        .neq('role', 'removed')
        .order('joined_at', ascending: false)
        .limit(50);
    return [for (final row in rows) _group(row['group'] as Map<String, dynamic>)];
  }

  /// The groups in [city] (not sub-groups), biggest first with staff visibility levels applied, [groupsPageSize] at a
  /// time, after [after]. The server keeps the order because the levels are private.
  Future<List<CommunityGroup>> cityGroups(String city, {CommunityGroup? after}) async {
    final rows = await _client.rpc<List<dynamic>>('city_groups', params: {'city': city, 'after_group': after?.id});
    return rows.cast<Map<String, dynamic>>().map(_group).toList();
  }

  Future<CommunityGroup> group(String groupId) async =>
      _group(await _client.from('community_groups').select(CommunityGroup.columns).eq('id', groupId).single());

  /// The reader's role in the group, or null if they are not in it.
  Future<GroupRole?> myRole(String groupId, String myId) async {
    final row = await _client.from('community_group_members').select('role').eq('group_id', groupId).eq('user_id', myId).maybeSingle();
    return row == null ? null : GroupRole.values.byName(row['role'] as String);
  }

  /// A group's sub-groups, biggest first (up to 50).
  Future<List<CommunityGroup>> subGroups(String groupId) async {
    final rows = await _client
        .from('community_groups')
        .select(CommunityGroup.columns)
        .eq('parent_id', groupId)
        .order('member_count', ascending: false)
        .order('id', ascending: true)
        .limit(50);
    return rows.map(_group).toList();
  }

  /// Members and admins, earliest first (up to 100), for the members list.
  Future<List<GroupMember>> members(String groupId) async {
    final rows = await _client
        .from('community_group_members')
        .select('role, profile:profiles!community_group_members_user_id_fkey!inner(id, full_name, avatar_path)')
        .eq('group_id', groupId)
        .neq('role', 'removed')
        .order('joined_at', ascending: true)
        .limit(100);
    return [
      for (final row in rows)
        (
          id: (row['profile'] as Map<String, dynamic>)['id'] as String,
          name: (row['profile'] as Map<String, dynamic>)['full_name'] as String,
          photoPath: (row['profile'] as Map<String, dynamic>)['avatar_path'] as String?,
          isAdmin: row['role'] == 'admin',
        ),
    ];
  }

  /// Creates a group in the reader's city (or a sub-group of [parentId]) with the reader as admin. Returns its id.
  Future<String> create(String name, {String? description, String? parentId}) => _client.rpc<String>(
        'create_community_group',
        params: {'name': name, 'description': description, 'parent': parentId},
      );

  Future<void> join(String groupId) => _client.rpc<void>('join_community_group', params: {'community': groupId});

  Future<void> leave(String groupId) => _client.rpc<void>('leave_community_group', params: {'community': groupId});

  /// Admins only: the member cannot rejoin.
  Future<void> removeMember(String groupId, String personId) =>
      _client.rpc<void>('remove_community_member', params: {'community': groupId, 'person': personId});

  /// Admins only: the thread disappears for everyone.
  Future<void> removeThread(String threadId) => _client.rpc<void>('remove_group_thread', params: {'thread': threadId});

  /// The group's threads, most upvoted first, [groupsPageSize] at a time, after [after]. ponytail: counts can change
  /// between pages, so a thread may rarely move across the cursor; fine for a discussion list.
  Future<List<GroupThread>> threads(String groupId, {GroupThread? after}) async {
    var query = _client.from('group_threads').select(GroupThread.columns).eq('group_id', groupId);
    if (after != null) {
      query = query.lte('upvote_count', after.upvoteCount).or(
            'upvote_count.lt.${after.upvoteCount},and(upvote_count.eq.${after.upvoteCount},id.lt.${after.id})',
          );
    }
    final rows = await query.order('upvote_count', ascending: false).order('id', ascending: false).limit(groupsPageSize);
    return rows.map(GroupThread.fromRow).toList();
  }

  Future<GroupThread> thread(String threadId) async =>
      GroupThread.fromRow(await _client.from('group_threads').select(GroupThread.columns).eq('id', threadId).single());

  Future<void> startThread(String groupId, String title, String? body) =>
      _client.from('group_threads').insert({'group_id': groupId, 'title': title, 'body': body});

  /// Upvoting twice (a retry) is not an error.
  Future<void> upvote(String threadId) async {
    await ignoreDuplicate(_client.from('group_thread_upvotes').insert({'thread_id': threadId}));
  }

  Future<void> removeUpvote(String threadId) => _client.from('group_thread_upvotes').delete().eq('thread_id', threadId);

  /// A thread's replies, oldest first, [groupsPageSize] at a time, after [after].
  Future<List<ThreadReply>> replies(String threadId, {ThreadReply? after}) async {
    final query = _client.from('group_thread_replies').select(ThreadReply.columns).eq('thread_id', threadId);
    final rows = await query.pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: groupsPageSize, oldestFirst: true);
    return rows.map(ThreadReply.fromRow).toList();
  }

  /// Saves a reply and returns it as others will see it.
  Future<ThreadReply> reply(String threadId, String body) async => ThreadReply.fromRow(
        await _client.from('group_thread_replies').insert({'thread_id': threadId, 'body': body}).select(ThreadReply.columns).single(),
      );
}
