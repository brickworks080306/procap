import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/paged_list.dart';
import 'connections_repository.dart';
import 'team_repository.dart';

final connectionStatusProvider = FutureProvider.autoDispose.family<ConnectionStatus, String>(
  (ref, personId) => ref.watch(connectionsRepositoryProvider).status(personId),
);

/// False only for a private account the reader may not see yet: their profile shows a lock.
final canSeeContentProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, personId) => ref.watch(connectionsRepositoryProvider).canSeeContent(personId),
);

final followStatusProvider = FutureProvider.autoDispose.family<FollowStatus, String>(
  (ref, personId) => ref.watch(connectionsRepositoryProvider).followStatus(personId),
);

final connectionRequestsProvider =
    FutureProvider.autoDispose<List<NetworkPerson>>((ref) => ref.watch(connectionsRepositoryProvider).requests());

final connectionSuggestionsProvider =
    FutureProvider.autoDispose<List<NetworkPerson>>((ref) => ref.watch(connectionsRepositoryProvider).suggestions());

/// "My connections", newest first.
final myConnectionsProvider =
    AsyncNotifierProvider.autoDispose<MyConnectionsController, PagedList<NetworkPerson>>(MyConnectionsController.new);

class MyConnectionsController extends PagedListController<NetworkPerson> {
  @override
  int get pageSize => connectionsPageSize;

  @override
  Future<List<NetworkPerson>> fetchPage(NetworkPerson? after) => ref.read(connectionsRepositoryProvider).connections(after: after);
}

/// How many follow someone and how many they follow, on their profile card.
final followCountsProvider = FutureProvider.autoDispose.family<FollowCounts?, String>(
  (ref, personId) => ref.watch(connectionsRepositoryProvider).followCounts(personId),
);

/// Someone's Followers (followers: true) or Following list, newest first.
final followListProvider = AsyncNotifierProvider.autoDispose
    .family<FollowListController, PagedList<NetworkPerson>, ({String personId, bool followers})>(FollowListController.new);

class FollowListController extends PagedListController<NetworkPerson> {
  FollowListController(this.list);

  final ({String personId, bool followers}) list;

  @override
  int get pageSize => connectionsPageSize;

  @override
  Future<List<NetworkPerson>> fetchPage(NetworkPerson? after) =>
      ref.read(connectionsRepositoryProvider).follows(list.personId, followers: list.followers, after: after);
}

/// People asking to follow my private account, newest first.
final followRequestsProvider =
    AsyncNotifierProvider.autoDispose<FollowRequestsController, PagedList<NetworkPerson>>(FollowRequestsController.new);

class FollowRequestsController extends PagedListController<NetworkPerson> {
  @override
  int get pageSize => connectionsPageSize;

  @override
  Future<List<NetworkPerson>> fetchPage(NetworkPerson? after) => ref.read(connectionsRepositoryProvider).followRequests(after: after);
}

/// The people above someone in their team tree, from the top down.
final teamLeadersProvider = FutureProvider.autoDispose.family<List<TeamPerson>, String>(
  (ref, personId) => ref.watch(teamRepositoryProvider).leaders(personId),
);

/// The people directly under someone in their team tree, newest first.
final teamMembersProvider =
    AsyncNotifierProvider.autoDispose.family<TeamMembersController, PagedList<TeamPerson>, String>(TeamMembersController.new);

class TeamMembersController extends PagedListController<TeamPerson> {
  TeamMembersController(this.personId);

  final String personId;

  @override
  int get pageSize => teamPageSize;

  @override
  Future<List<TeamPerson>> fetchPage(TeamPerson? after) => ref.read(teamRepositoryProvider).members(personId, after: after);
}

/// Leaders inviting me into their team, newest first.
final teamInvitesProvider =
    AsyncNotifierProvider.autoDispose<TeamInvitesController, PagedList<TeamPerson>>(TeamInvitesController.new);

class TeamInvitesController extends PagedListController<TeamPerson> {
  @override
  int get pageSize => teamPageSize;

  @override
  Future<List<TeamPerson>> fetchPage(TeamPerson? after) => ref.read(teamRepositoryProvider).invites(after: after);
}

final teamLinkProvider = FutureProvider.autoDispose.family<TeamLink, String>(
  (ref, personId) => ref.watch(teamRepositoryProvider).linkWith(personId),
);

final teamVisibilityProvider = FutureProvider.autoDispose<TeamVisibility>((ref) => ref.watch(teamRepositoryProvider).myVisibility());
