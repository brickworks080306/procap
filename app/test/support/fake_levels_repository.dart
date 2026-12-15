import 'package:procap/features/levels/levels_repository.dart';

/// Someone at Bronze, where stories and community groups open.
const bronzeLevel = MyLevel(points: 250, level: 2, levelMin: 200, nextMin: 600, streakDays: 0, longestDays: 0);

/// Points in memory, for tests: [level] is where the person stands, [events] their history newest first, [earned]
/// their badges; set [error] to make loading fail.
class FakeLevelsRepository implements LevelsRepository {
  FakeLevelsRepository({MyLevel? level, List<PointEvent>? events, List<EarnedBadge>? badges})
      : level = level ?? const MyLevel(points: 0, level: 1, levelMin: 0, nextMin: 200, streakDays: 0, longestDays: 0),
        events = events ?? [],
        earned = badges ?? [];

  MyLevel level;

  /// Other people's levels; anyone not here is at level 1.
  final Map<String, int> personLevels = {};

  /// Who each peopleLevels() call asked for.
  final List<List<String>> levelCalls = [];
  final List<PointEvent> events;
  Object? error;

  /// The city leaderboard of all time, and of this week.
  List<LeaderboardEntry> allTime = [];
  List<LeaderboardEntry> thisWeek = [];

  /// The person's badges; [markBadgesSeen] marks them all seen.
  List<EarnedBadge> earned;

  @override
  Future<MyLevel> myLevel() async {
    if (error case final error?) throw error;
    return level;
  }

  @override
  Future<List<PointEvent>> history({PointEvent? after}) async {
    if (error case final error?) throw error;
    final start = after == null ? 0 : events.indexOf(after) + 1;
    return events.skip(start).take(pointsPageSize).toList();
  }

  @override
  Future<List<EarnedBadge>> badges() async {
    if (error case final error?) throw error;
    return earned;
  }

  @override
  Future<void> markBadgesSeen() async {
    earned = [for (final badge in earned) EarnedBadge(badge: badge.badge, earnedAt: badge.earnedAt, number: badge.number, seen: true)];
  }

  @override
  Future<List<LeaderboardEntry>> cityLeaderboard({required bool allTime}) async {
    if (error case final error?) throw error;
    return allTime ? this.allTime : thisWeek;
  }

  @override
  Future<Map<String, int>> peopleLevels(List<String> people) async {
    levelCalls.add(people);
    return {for (final id in people) id: personLevels[id] ?? 1};
  }
}
