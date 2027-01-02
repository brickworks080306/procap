import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The periods insights cover, in days.
const insightPeriods = [7, 30, 90];

/// How many profile visitors load at a time (the server's page size).
const visitorsPageSize = 20;

/// The four tiles for a period, and the same figures for the period before it. [reached] is null until the hourly
/// roll-up has run once. Visitors who show no name, and every visitor when the person shows no name of their own,
/// are counted in [privateVisitors].
class InsightsSummary {
  const InsightsSummary({
    required this.profileVisits,
    required this.previousProfileVisits,
    required this.postViews,
    required this.previousPostViews,
    required this.reached,
    required this.engagement,
    required this.previousEngagement,
    required this.followersNet,
    required this.previousFollowersNet,
    required this.namedVisitors,
    required this.privateVisitors,
    required this.showsNames,
  });

  factory InsightsSummary.fromRow(Map<String, dynamic> row) => InsightsSummary(
        profileVisits: row['profile_visits'] as int,
        previousProfileVisits: row['previous_profile_visits'] as int,
        postViews: row['post_views'] as int,
        previousPostViews: row['previous_post_views'] as int,
        reached: row['reached'] as int?,
        engagement: row['engagement'] as int,
        previousEngagement: row['previous_engagement'] as int,
        followersNet: row['followers_net'] as int,
        previousFollowersNet: row['previous_followers_net'] as int,
        namedVisitors: row['named_visitors'] as int,
        privateVisitors: row['private_visitors'] as int,
        showsNames: row['shows_names'] as bool,
      );

  final int profileVisits;
  final int previousProfileVisits;
  final int postViews;
  final int previousPostViews;
  final int? reached;
  final int engagement;
  final int previousEngagement;
  final int followersNet;
  final int previousFollowersNet;
  final int namedVisitors;
  final int privateVisitors;
  final bool showsNames;
}

/// One day of the trend line.
class InsightsDay {
  const InsightsDay({
    required this.day,
    required this.profileVisits,
    required this.postViews,
    required this.engagement,
    required this.followersNet,
    this.likes = 0,
    this.comments = 0,
    this.shares = 0,
  });

  factory InsightsDay.fromRow(Map<String, dynamic> row) => InsightsDay(
        day: DateTime.parse(row['day'] as String),
        profileVisits: row['profile_visits'] as int,
        postViews: row['post_views'] as int,
        engagement: row['engagement'] as int,
        followersNet: row['followers_net'] as int,
        likes: row['likes'] as int,
        comments: row['comments'] as int,
        shares: row['shares'] as int,
      );

  final DateTime day;
  final int profileVisits;
  final int postViews;
  final int engagement;
  final int followersNet;
  final int likes;
  final int comments;
  final int shares;
}

/// One of the person's best posts in the period.
class TopPost {
  const TopPost({
    required this.id,
    required this.body,
    required this.photoUrl,
    required this.reached,
    required this.likes,
    required this.comments,
    required this.shares,
  });

  final String id;
  final String? body;
  final String? photoUrl;
  final int reached;
  final int likes;
  final int comments;
  final int shares;
}

/// A city or level with how many of the person's viewers it holds (5 or more; smaller groups are never sent).
class AudienceGroup {
  const AudienceGroup({required this.isCity, required this.label, required this.people});

  final bool isCity;

  /// A city's key ('jaipur') or a level's number ('3').
  final String label;
  final int people;
}

/// The numbers for one of the person's posts. [boostViews] and [boostReached] count only the boost's sponsored views.
class PostInsights {
  const PostInsights({
    required this.views,
    required this.reached,
    required this.likes,
    required this.comments,
    required this.shares,
    required this.saves,
    required this.boostViews,
    required this.boostReached,
  });

  final int views;
  final int reached;
  final int likes;
  final int comments;
  final int shares;
  final int saves;
  final int boostViews;
  final int boostReached;
}

/// One day of a post: its views, and likes, comments and shares by other people.
class PostDay {
  const PostDay({required this.day, required this.views, required this.reactions});

  final DateTime day;
  final int views;
  final int reactions;
}

/// A visitor who shows their name, as only a person who shows theirs sees.
class ProfileVisitor {
  const ProfileVisitor({required this.id, required this.fullName, required this.avatarPath, required this.city, required this.visitedAt});

  final String id;
  final String fullName;
  final String? avatarPath;
  final String city;
  final DateTime visitedAt;
}

final insightsRepositoryProvider = Provider<InsightsRepository>((ref) => InsightsRepository(Supabase.instance.client));

/// Counts one visit to a profile while it is open. Best effort: a visit that fails to count never bothers anyone.
final profileVisitProvider = FutureProvider.autoDispose.family<void, String>(
  (ref, profileId) => ref.read(insightsRepositoryProvider).countProfileVisit(profileId).catchError((Object _) {}),
);

/// Reads the signed-in person's own insights and counts what they see. Every function works only on the caller's own
/// data; the server decides what counts (once a day, never your own, only what you may see).
class InsightsRepository {
  InsightsRepository(this._client);

  final SupabaseClient _client;

  Future<InsightsSummary> summary(int days) async {
    final rows = await _client.rpc<List<dynamic>>('my_insights', params: {'days': days});
    return InsightsSummary.fromRow(rows.single as Map<String, dynamic>);
  }

  Future<List<InsightsDay>> trend(int days) async {
    final rows = await _client.rpc<List<dynamic>>('my_insights_trend', params: {'days': days});
    return [for (final row in rows.cast<Map<String, dynamic>>()) InsightsDay.fromRow(row)];
  }

  Future<List<TopPost>> topPosts(int days) async {
    final me = _client.auth.currentUser!.id;
    final photos = _client.storage.from('post-photos');
    final rows = await _client.rpc<List<dynamic>>('my_top_posts', params: {'days': days});
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        TopPost(
          id: row['post_id'] as String,
          body: row['body'] as String?,
          photoUrl: switch (row['photo']) { {'id': final String id} => photos.getPublicUrl('$me/$id-preview'), _ => null },
          reached: row['reached'] as int,
          likes: row['likes'] as int,
          comments: row['comments'] as int,
          shares: row['shares'] as int,
        ),
    ];
  }

  Future<List<AudienceGroup>> audience(int days) async {
    final rows = await _client.rpc<List<dynamic>>('my_audience', params: {'days': days});
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        AudienceGroup(isCity: row['kind'] == 'city', label: row['label'] as String, people: row['people'] as int),
    ];
  }

  Future<PostInsights> postInsights(String postId) async {
    final rows = await _client.rpc<List<dynamic>>('post_insights', params: {'post': postId});
    final row = rows.single as Map<String, dynamic>;
    return PostInsights(
      views: row['views'] as int,
      reached: row['reached'] as int,
      likes: row['likes'] as int,
      comments: row['comments'] as int,
      shares: row['shares'] as int,
      saves: row['saves'] as int,
      boostViews: row['boost_views'] as int,
      boostReached: row['boost_reached'] as int,
    );
  }

  /// The post's days since it was posted, at most the last 30, oldest first.
  Future<List<PostDay>> postTrend(String postId) async {
    final rows = await _client.rpc<List<dynamic>>('post_insights_trend', params: {'post': postId});
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        PostDay(day: DateTime.parse(row['day'] as String), views: row['views'] as int, reactions: row['reactions'] as int),
    ];
  }

  /// Visitors who show their names, newest first, after [after].
  Future<List<ProfileVisitor>> visitors({ProfileVisitor? after}) async {
    final rows = await _client.rpc<List<dynamic>>(
      'profile_visitors',
      params: {'before_at': after?.visitedAt.toUtc().toIso8601String(), 'before_id': after?.id},
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        ProfileVisitor(
          id: row['visitor_id'] as String,
          fullName: row['full_name'] as String,
          avatarPath: row['avatar_path'] as String?,
          city: row['city'] as String,
          visitedAt: DateTime.parse(row['visited_at'] as String),
        ),
    ];
  }

  Future<void> countPostViews(List<String> postIds) => _client.rpc<void>('count_post_views', params: {'post_ids': postIds});

  Future<void> countPostShare(String postId) => _client.rpc<void>('count_post_share', params: {'post': postId});

  Future<void> countProfileVisit(String profileId) => _client.rpc<void>('count_profile_visit', params: {'profile': profileId});
}
