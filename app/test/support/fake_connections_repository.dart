import 'package:procap/features/network/connections_repository.dart';
import 'package:procap/features/profile/city.dart';

/// Connections in memory, for tests, following the server's rules (a declined request looks pending to its sender).
class FakeConnectionsRepository implements ConnectionsRepository {
  FakeConnectionsRepository({List<NetworkPerson>? requests, List<NetworkPerson>? suggestions, List<NetworkPerson>? connections})
      : requestList = requests ?? [],
        suggestionList = suggestions ?? [],
        connectionList = connections ?? [];

  final Map<String, ConnectionStatus> statuses = {};
  final List<NetworkPerson> requestList;
  final List<NetworkPerson> suggestionList;
  final List<NetworkPerson> connectionList;
  final Set<String> following = {};

  /// What every profile's Followers and Following counts say.
  FollowCounts counts = (followers: 0, following: 0);

  /// What the Followers and Following lists show, newest first.
  final List<NetworkPerson> followerList = [];
  final List<NetworkPerson> followingList = [];

  @override
  Future<ConnectionStatus> status(String personId) async => statuses[personId] ?? ConnectionStatus.none;

  @override
  Future<ConnectionStatus> request(String personId) async {
    final current = await status(personId);
    if (current == ConnectionStatus.requestReceived) {
      await accept(personId);
    } else if (current == ConnectionStatus.none) {
      statuses[personId] = ConnectionStatus.requested;
      suggestionList.removeWhere((person) => person.id == personId);
    }
    return status(personId);
  }

  @override
  Future<void> accept(String personId) async {
    statuses[personId] = ConnectionStatus.connected;
    final person = requestList.where((person) => person.id == personId).firstOrNull;
    requestList.removeWhere((person) => person.id == personId);
    if (person != null) connectionList.insert(0, person);
  }

  @override
  Future<void> remove(String personId) async {
    statuses.remove(personId);
    requestList.removeWhere((person) => person.id == personId);
    connectionList.removeWhere((person) => person.id == personId);
  }

  @override
  Future<List<NetworkPerson>> requests() async => [...requestList];

  @override
  Future<List<NetworkPerson>> suggestions() async => [...suggestionList];

  @override
  Future<List<NetworkPerson>> connections({NetworkPerson? after}) async {
    final start = after == null ? 0 : connectionList.indexOf(after) + 1;
    return connectionList.skip(start).take(connectionsPageSize).toList();
  }

  @override
  Future<FollowCounts?> followCounts(String personId) async => counts;

  @override
  Future<List<NetworkPerson>> follows(String personId, {required bool followers, NetworkPerson? after}) async {
    final list = followers ? followerList : followingList;
    final start = after == null ? 0 : list.indexOf(after) + 1;
    return list.skip(start).take(connectionsPageSize).toList();
  }

  /// People whose accounts are private: following them sends a request.
  final Set<String> privateAccounts = {};
  final Set<String> requested = {};

  /// People asking to follow the signed-in person, newest first.
  final List<NetworkPerson> followRequestList = [];

  @override
  Future<FollowStatus> followStatus(String personId) async => following.contains(personId)
      ? FollowStatus.following
      : requested.contains(personId)
          ? FollowStatus.requested
          : FollowStatus.none;

  @override
  Future<FollowStatus> follow(String personId) async {
    if (!following.contains(personId)) (privateAccounts.contains(personId) ? requested : following).add(personId);
    return followStatus(personId);
  }

  /// Who the signed-in person may see: anyone not private, or followed or connected.
  @override
  Future<bool> canSeeContent(String personId) async =>
      !privateAccounts.contains(personId) || following.contains(personId) || statuses[personId] == ConnectionStatus.connected;

  @override
  Future<void> unfollow(String personId) async => following.remove(personId);

  @override
  Future<void> cancelFollowRequest(String personId) async => requested.remove(personId);

  @override
  Future<List<NetworkPerson>> followRequests({NetworkPerson? after}) async {
    final start = after == null ? 0 : followRequestList.indexOf(after) + 1;
    return followRequestList.skip(start).take(connectionsPageSize).toList();
  }

  @override
  Future<void> approveFollowRequest(String personId) async {
    final person = followRequestList.firstWhere((person) => person.id == personId);
    followRequestList.remove(person);
    followerList.insert(0, person);
  }

  @override
  Future<void> declineFollowRequest(String personId) async => followRequestList.removeWhere((person) => person.id == personId);
}

NetworkPerson samplePerson(String id, String name, {String? company}) =>
    NetworkPerson(id: id, fullName: name, city: City.jaipur, companyName: company, since: DateTime.utc(2026, 11, 14));
