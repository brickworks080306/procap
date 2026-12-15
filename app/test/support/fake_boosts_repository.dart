import 'package:procap/features/feed/boosts_repository.dart';

/// Records boosts sent and stopped; [mine] is what My boosts shows, and [sendError] is what sending throws.
class FakeBoostsRepository implements BoostsRepository {
  FakeBoostsRepository({List<MyBoost>? mine, this.sendError}) : mine = mine ?? [];

  final Object? sendError;

  final List<MyBoost> mine;
  final List<({String postId, List<String> cities, int days, int budgetPaise})> sent = [];
  final List<String> stoppedIds = [];

  @override
  Future<void> boostPost(String postId, {required List<String> cities, required int days, required int budgetPaise}) async {
    if (sendError case final error?) throw error;
    sent.add((postId: postId, cities: cities, days: days, budgetPaise: budgetPaise));
  }

  @override
  Future<List<MyBoost>> fetchMyBoostsPage({MyBoost? after}) async => after == null ? mine : [];

  @override
  Future<void> stopBoost(String boostId) async => stoppedIds.add(boostId);
}
