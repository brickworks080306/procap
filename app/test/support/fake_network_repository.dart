import 'package:procap/features/network/network_repository.dart';
import 'package:procap/features/profile/city.dart';

/// Follows, friends and suggestions in memory, for tests.
class FakeNetworkRepository implements NetworkRepository {
  FakeNetworkRepository({List<NetworkPerson>? suggestions, List<NetworkPerson>? friends})
      : suggestionList = suggestions ?? [],
        friendList = friends ?? [];

  final List<NetworkPerson> suggestionList;
  final List<NetworkPerson> friendList;
  final Set<String> following = {};

  /// What every profile's Followers and Following counts say.
  FollowCounts counts = (followers: 0, following: 0);

  /// What the Followers and Following lists show, newest first.
  final List<NetworkPerson> followerList = [];
  final List<NetworkPerson> followingList = [];

  @override
  Future<List<NetworkPerson>> peopleYouMayKnow() async => [...suggestionList];

  @override
  Future<List<NetworkPerson>> friends({NetworkPerson? after}) async {
    final start = after == null ? 0 : friendList.indexOf(after) + 1;
    return friendList.skip(start).take(networkPageSize).toList();
  }

  @override
  Future<FollowCounts?> followCounts(String personId) async => counts;

  @override
  Future<List<NetworkPerson>> follows(String personId, {required bool followers, NetworkPerson? after}) async {
    final list = followers ? followerList : followingList;
    final start = after == null ? 0 : list.indexOf(after) + 1;
    return list.skip(start).take(networkPageSize).toList();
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

  /// Who the signed-in person may see: anyone not private, or followed.
  @override
  Future<bool> canSeeContent(String personId) async =>
      !privateAccounts.contains(personId) || following.contains(personId);

  @override
  Future<void> unfollow(String personId) async => following.remove(personId);

  @override
  Future<void> cancelFollowRequest(String personId) async => requested.remove(personId);

  @override
  Future<List<NetworkPerson>> followRequests({NetworkPerson? after}) async {
    final start = after == null ? 0 : followRequestList.indexOf(after) + 1;
    return followRequestList.skip(start).take(networkPageSize).toList();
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
