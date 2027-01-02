import 'package:procap/features/insights/insights_repository.dart';

/// Gives fixed insights and records what was counted: [viewedPostIds], [sharedPostIds], [visitedProfileIds].
class FakeInsightsRepository implements InsightsRepository {
  FakeInsightsRepository({
    InsightsSummary? summary,
    this.trendDays = const [],
    this.top = const [],
    this.groups = const [],
    this.visitorList = const [],
    PostInsights? post,
    this.postDays = const [],
  })  : summaryValue = summary ?? emptySummary,
        post = post ?? const PostInsights(views: 0, reached: 0, likes: 0, comments: 0, shares: 0, saves: 0, boostViews: 0, boostReached: 0);

  static const emptySummary = InsightsSummary(
    profileVisits: 0,
    previousProfileVisits: 0,
    postViews: 0,
    previousPostViews: 0,
    reached: 0,
    engagement: 0,
    previousEngagement: 0,
    followersNet: 0,
    previousFollowersNet: 0,
    namedVisitors: 0,
    privateVisitors: 0,
    showsNames: false,
  );

  final InsightsSummary summaryValue;
  final List<InsightsDay> trendDays;
  final List<TopPost> top;
  final List<AudienceGroup> groups;
  final List<ProfileVisitor> visitorList;
  final PostInsights post;
  final List<PostDay> postDays;

  final List<int> summaryDays = [];
  final List<String> viewedPostIds = [];
  final List<String> sharedPostIds = [];
  final List<String> visitedProfileIds = [];

  @override
  Future<InsightsSummary> summary(int days) async {
    summaryDays.add(days);
    return summaryValue;
  }

  @override
  Future<List<InsightsDay>> trend(int days) async => trendDays;

  @override
  Future<List<TopPost>> topPosts(int days) async => top;

  @override
  Future<List<AudienceGroup>> audience(int days) async => groups;

  @override
  Future<PostInsights> postInsights(String postId) async => post;

  @override
  Future<List<PostDay>> postTrend(String postId) async => postDays;

  @override
  Future<List<ProfileVisitor>> visitors({ProfileVisitor? after}) async => after == null ? visitorList : [];

  @override
  Future<void> countPostViews(List<String> postIds) async => viewedPostIds.addAll(postIds);

  @override
  Future<void> countPostShare(String postId) async => sharedPostIds.add(postId);

  @override
  Future<void> countProfileVisit(String profileId) async => visitedProfileIds.add(profileId);
}
