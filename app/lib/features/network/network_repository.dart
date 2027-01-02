import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../profile/city.dart';

final networkRepositoryProvider = Provider<NetworkRepository>((ref) => NetworkRepository(Supabase.instance.client));

/// People per page of a network list; matches my_friends() and follow_list() in the database.
const networkPageSize = 20;

/// How many people follow someone, and how many they follow.
typedef FollowCounts = ({int followers, int following});

/// Someone in a network list: a follower, a suggestion or a friend.
class NetworkPerson {
  const NetworkPerson({
    required this.id,
    required this.fullName,
    this.photoPath,
    required this.city,
    this.companyName,
    this.since,
    this.followedByMe,
  });

  final String id;
  final String fullName;
  final String? photoPath;
  final City city;
  final String? companyName;

  /// When the follow began, or when they asked (requests); the cursor for the next page.
  final DateTime? since;

  /// Whether the reader follows this person; only Followers and Following lists say.
  final bool? followedByMe;

  factory NetworkPerson.fromRow(Map<String, dynamic> row, {String? sinceColumn}) => NetworkPerson(
        id: row['person_id'] as String,
        fullName: row['full_name'] as String,
        photoPath: row['avatar_path'] as String?,
        city: City.values.byName(row['city'] as String),
        companyName: row['company_name'] as String?,
        since: sinceColumn == null ? null : DateTime.parse(row[sinceColumn] as String),
        followedByMe: row['followed_by_me'] as bool?,
      );
}

/// Whether I follow someone; requested while their private account has not said yes.
enum FollowStatus { none, requested, following }

/// Follows, follow requests, friends (people who follow each other) and suggestions.
class NetworkRepository {
  NetworkRepository(this._client);

  final SupabaseClient _client;

  /// Up to 20 people I do not follow yet: those my contacts follow, from my company or my city.
  Future<List<NetworkPerson>> peopleYouMayKnow() async {
    final rows = await _client.rpc<List<dynamic>>('people_you_may_know');
    return [for (final row in rows) NetworkPerson.fromRow(row as Map<String, dynamic>)];
  }

  /// My friends (we follow each other), newest first, [networkPageSize] at a time, after [after].
  Future<List<NetworkPerson>> friends({NetworkPerson? after}) async {
    final rows = await _client.rpc<List<dynamic>>('my_friends', params: {
      if (after?.since case final since?) 'before_at': since.toUtc().toIso8601String(),
      if (after != null) 'before_id': after.id,
    });
    return [for (final row in rows) NetworkPerson.fromRow(row as Map<String, dynamic>, sinceColumn: 'followed_at')];
  }

  /// How many people follow [personId] and how many they follow; null for a profile the reader cannot see.
  Future<FollowCounts?> followCounts(String personId) async {
    final rows = await _client.rpc<List<dynamic>>('follow_counts', params: {'person': personId});
    if (rows.isEmpty) return null;
    final row = rows.single as Map<String, dynamic>;
    return (followers: row['followers'] as int, following: row['following'] as int);
  }

  /// The people who follow [personId] ([followers]) or whom they follow, newest first, [networkPageSize] at a time,
  /// after [after]. Anyone's lists, like Instagram's; deleted and suspended accounts are left out.
  Future<List<NetworkPerson>> follows(String personId, {required bool followers, NetworkPerson? after}) async {
    final rows = await _client.rpc<List<dynamic>>('follow_list', params: {
      'person': personId,
      'followers': followers,
      if (after?.since case final since?) 'before_at': since.toUtc().toIso8601String(),
      if (after != null) 'before_id': after.id,
    });
    return [for (final row in rows) NetworkPerson.fromRow(row as Map<String, dynamic>, sinceColumn: 'followed_at')];
  }

  /// Following them, asked to (their account is private), or neither.
  Future<FollowStatus> followStatus(String personId) async =>
      FollowStatus.values.byName(await _client.rpc<String>('follow_status', params: {'person': personId}));

  /// Follows the person, or asks to if their account is private. Returns the new status; a retry is not an error.
  Future<FollowStatus> follow(String personId) async =>
      FollowStatus.values.byName(await _client.rpc<String>('follow_person', params: {'person': personId}));

  /// Whether I see their posts, portfolio, tours and follower lists; false only for a private account I may not.
  Future<bool> canSeeContent(String personId) => _client.rpc<bool>('can_see_content', params: {'person': personId});

  // Each delete names both sides, so it is one primary-key lookup.
  String get _me => _client.auth.currentUser!.id;

  Future<void> unfollow(String personId) => _client.from('follows').delete().eq('follower_id', _me).eq('followee_id', personId);

  /// Takes back a follow request they have not answered.
  Future<void> cancelFollowRequest(String personId) =>
      _client.from('follow_requests').delete().eq('requester_id', _me).eq('target_id', personId);

  /// People asking to follow my private account, newest first, [networkPageSize] at a time, after [after].
  Future<List<NetworkPerson>> followRequests({NetworkPerson? after}) async {
    final rows = await _client.rpc<List<dynamic>>('my_follow_requests', params: {
      if (after?.since case final since?) 'before_at': since.toUtc().toIso8601String(),
      if (after != null) 'before_id': after.id,
    });
    return [for (final row in rows) NetworkPerson.fromRow(row as Map<String, dynamic>, sinceColumn: 'requested_at')];
  }

  Future<void> approveFollowRequest(String personId) => _client.rpc<void>('approve_follow_request', params: {'requester': personId});

  Future<void> declineFollowRequest(String personId) =>
      _client.from('follow_requests').delete().eq('requester_id', personId).eq('target_id', _me);
}
