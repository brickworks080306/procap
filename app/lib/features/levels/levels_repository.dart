import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/paged_list.dart';
import '../../core/time_cursor.dart';

const pointsPageSize = 20;

final levelsRepositoryProvider = Provider<LevelsRepository>((ref) => LevelsRepository(Supabase.instance.client));

/// The signed-in person's points, level and streak.
final myLevelProvider = FutureProvider.autoDispose<MyLevel>((ref) => ref.watch(levelsRepositoryProvider).myLevel());

/// Every badge the signed-in person has, oldest first. At most one of each, so the list is short and loads whole.
final myBadgesProvider = FutureProvider.autoDispose<List<EarnedBadge>>((ref) => ref.watch(levelsRepositoryProvider).badges());

/// The top 50 in your city, of all time (true) or this week (false), worked out every hour on the server.
final cityLeaderboardProvider = FutureProvider.autoDispose.family<List<LeaderboardEntry>, bool>(
    (ref, allTime) => ref.watch(levelsRepositoryProvider).cityLeaderboard(allTime: allTime));

/// Every award and reversal, newest first.
final pointsHistoryProvider = AsyncNotifierProvider.autoDispose<PointsHistoryController, PagedList<PointEvent>>(PointsHistoryController.new);

class PointsHistoryController extends PagedListController<PointEvent> {
  @override
  int get pageSize => pointsPageSize;

  @override
  Future<List<PointEvent>> fetchPage(PointEvent? after) => ref.read(levelsRepositoryProvider).history(after: after);
}

/// Where someone stands: their points, the level those reach (1 to 6), the points that level starts at and the next
/// one starts at (null at the top level), and their daily streak.
class MyLevel {
  const MyLevel({required this.points, required this.level, required this.levelMin, this.nextMin, required this.streakDays, required this.longestDays});

  final int points;
  final int level;
  final int levelMin;
  final int? nextMin;
  final int streakDays;
  final int longestDays;

  /// How far through this level, 0 to 1; 1 at the top level.
  double get progress => switch (nextMin) {
        final next? => ((points - levelMin) / (next - levelMin)).clamp(0.0, 1.0),
        null => 1,
      };

  factory MyLevel.fromRow(Map<String, dynamic> row) => MyLevel(
        points: row['points'] as int,
        level: row['level'] as int,
        levelMin: row['level_min'] as int,
        nextMin: row['next_min'] as int?,
        streakDays: row['streak_days'] as int,
        longestDays: row['longest_days'] as int,
      );
}

/// What a row of points was for. The names match point_events.source.
enum PointSource { post, postRemoved, postLiked, gameLevel, streakDay, streakWeek, teamMember }

/// One award (or reversal, with negative [points]).
class PointEvent {
  const PointEvent({required this.id, required this.source, required this.points, required this.createdAt});

  final String id;
  final PointSource source;
  final int points;
  final DateTime createdAt;

  static const _sources = {
    'post': PointSource.post,
    'post_removed': PointSource.postRemoved,
    'post_liked': PointSource.postLiked,
    'game_level': PointSource.gameLevel,
    'streak_day': PointSource.streakDay,
    'streak_week': PointSource.streakWeek,
    'team_member': PointSource.teamMember,
  };

  factory PointEvent.fromRow(Map<String, dynamic> row) => PointEvent(
        id: row['id'] as String,
        source: _sources[row['source'] as String]!,
        points: row['points'] as int,
        createdAt: DateTime.parse(row['created_at'] as String),
      );
}

/// A badge; reaching levels 2 to 6 counts as one too. The names match user_badges.badge_id.
enum BadgeKind {
  foundingMember('founding_member'),
  firstPost('first_post'),
  likedPost('liked_post'),
  streak7('streak_7'),
  streak30('streak_30'),
  games10('games_10'),
  level2('level_2'),
  level3('level_3'),
  level4('level_4'),
  level5('level_5'),
  level6('level_6');

  const BadgeKind(this.id);

  final String id;

  /// The level this badge stands for, or null for an ordinary badge.
  int? get level => id.startsWith('level_') ? int.parse(id.substring(6)) : null;

  static BadgeKind fromId(String id) => values.firstWhere((badge) => badge.id == id);
}

/// A badge someone has: when, their Founding Member [number] if it is that one, and whether the app has
/// celebrated it yet.
class EarnedBadge {
  const EarnedBadge({required this.badge, required this.earnedAt, this.number, required this.seen});

  final BadgeKind badge;
  final DateTime earnedAt;
  final int? number;
  final bool seen;

  factory EarnedBadge.fromRow(Map<String, dynamic> row) => EarnedBadge(
        badge: BadgeKind.fromId(row['badge_id'] as String),
        earnedAt: DateTime.parse(row['earned_at'] as String),
        number: row['number'] as int?,
        seen: row['seen_at'] != null,
      );
}

/// A place on the city leaderboard.
class LeaderboardEntry {
  const LeaderboardEntry({required this.place, required this.personId, required this.fullName, this.photoPath, required this.points, required this.level});

  final int place;
  final String personId;
  final String fullName;
  final String? photoPath;
  final int points;
  final int level;

  factory LeaderboardEntry.fromRow(Map<String, dynamic> row) => LeaderboardEntry(
        place: row['place'] as int,
        personId: row['person_id'] as String,
        fullName: row['full_name'] as String,
        photoPath: row['avatar_path'] as String?,
        points: row['points'] as int,
        level: row['level'] as int,
      );
}

/// Points are awarded only on the server, from what people do; the app reads its own.
class LevelsRepository {
  LevelsRepository(this._client);

  final SupabaseClient _client;

  Future<MyLevel> myLevel() async {
    final rows = await _client.rpc<List<dynamic>>('my_level');
    return MyLevel.fromRow(rows.single as Map<String, dynamic>);
  }

  /// Ranks are public, as on the city leaderboard; the points behind them are not.
  /// [people]'s levels by id, 100 at a time; closed accounts are missing.
  Future<Map<String, int>> peopleLevels(List<String> people) async {
    final levels = <String, int>{};
    for (var start = 0; start < people.length; start += 100) {
      final rows = await _client.rpc<List<dynamic>>('people_levels', params: {'people': people.skip(start).take(100).toList()});
      for (final row in rows.cast<Map<String, dynamic>>()) {
        levels[row['person_id'] as String] = row['level'] as int;
      }
    }
    return levels;
  }

  /// The signed-in person's badges (the table shows nobody else's).
  Future<List<EarnedBadge>> badges() async {
    final rows = await _client.from('user_badges').select('badge_id, number, earned_at, seen_at').order('earned_at').order('badge_id');
    return [for (final row in rows) EarnedBadge.fromRow(row)];
  }

  /// At most 50 rows, so one call; the server picks the person's city.
  Future<List<LeaderboardEntry>> cityLeaderboard({required bool allTime}) async {
    final rows = await _client.rpc<List<dynamic>>('city_leaderboard', params: {'all_time': allTime});
    return [for (final row in rows) LeaderboardEntry.fromRow(row as Map<String, dynamic>)];
  }

  /// Records that the new badges were celebrated, so they are not shown again.
  Future<void> markBadgesSeen() => _client.rpc<void>('mark_badges_seen');

  /// The signed-in person's rows (the table shows nobody else's), [pointsPageSize] at a time after [after].
  Future<List<PointEvent>> history({PointEvent? after}) async {
    final rows = await _client
        .from('point_events')
        .select('id, source, points, created_at')
        .pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: pointsPageSize);
    return [for (final row in rows) PointEvent.fromRow(row)];
  }
}
