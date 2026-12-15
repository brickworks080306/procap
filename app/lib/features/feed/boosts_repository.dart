import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/time_cursor.dart';

/// How many of the person's boosts load at a time.
const myBoostsPageSize = 20;

enum BoostStatus { pending, approved, rejected, stopped, finished }

/// One of the person's boosts of their own posts, with the numbers the server counts every few minutes.
class MyBoost {
  const MyBoost({
    required this.id,
    required this.postBody,
    required this.status,
    required this.reviewNote,
    required this.views,
    required this.reach,
    required this.clicks,
    required this.spentPaise,
    required this.budgetPaise,
    required this.createdAt,
  });

  factory MyBoost.fromRow(Map<String, dynamic> row) {
    final views = row['view_count'] as int;
    final budget = row['budget_paise'] as int;
    return MyBoost(
      id: row['id'] as String,
      postBody: (row['post'] as Map<String, dynamic>?)?['body'] as String? ?? '',
      status: BoostStatus.values.byName(row['status'] as String),
      reviewNote: row['review_note'] as String?,
      views: views,
      reach: row['reach'] as int,
      clicks: row['click_count'] as int,
      // Views can run a little past the budget between two counts; nobody pays more than the budget.
      spentPaise: (views * (row['view_price_paise'] as int)).clamp(0, budget),
      budgetPaise: budget,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }

  static const columns =
      'id, status, review_note, view_count, reach, click_count, view_price_paise, budget_paise, created_at, post:posts(body)';

  final String id;
  final String postBody;
  final BoostStatus status;
  final String? reviewNote;
  final int views;
  final int reach;
  final int clicks;
  final int spentPaise;
  final int budgetPaise;
  final DateTime createdAt;

  /// Waiting for review or running: the person can still stop it.
  bool get canStop => status == BoostStatus.pending || status == BoostStatus.approved;

  MyBoost stopped() => MyBoost(
        id: id,
        postBody: postBody,
        status: BoostStatus.stopped,
        reviewNote: reviewNote,
        views: views,
        reach: reach,
        clicks: clicks,
        spentPaise: spentPaise,
        budgetPaise: budgetPaise,
        createdAt: createdAt,
      );
}

final boostsRepositoryProvider = Provider<BoostsRepository>((ref) => BoostsRepository(Supabase.instance.client));

/// A person's boosts of their own posts. The database decides who may boost (their own post) and who sees
/// what (row-level security); a moderator approves each boost before it runs.
class BoostsRepository {
  BoostsRepository(this._client);

  final SupabaseClient _client;

  /// Sends the post for review, to run from today for [days] days. Empty [cities] means every city.
  Future<void> boostPost(String postId, {required List<String> cities, required int days, required int budgetPaise}) {
    final today = indiaToday(DateTime.now());
    return _client.from('boosts').insert({
      'post_id': postId,
      'cities': cities,
      'starts_on': _day(today),
      'ends_on': _day(today.add(Duration(days: days - 1))),
      'budget_paise': budgetPaise,
    });
  }

  /// The person's own boosts, newest first. A company's boosts are left out: they belong on the company's dashboard.
  Future<List<MyBoost>> fetchMyBoostsPage({MyBoost? after}) async {
    final rows = await _client
        .from('boosts')
        .select(MyBoost.columns)
        .isFilter('company_id', null)
        .eq('created_by', _client.auth.currentUser!.id)
        .pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: myBoostsPageSize);
    return rows.map(MyBoost.fromRow).toList();
  }

  Future<void> stopBoost(String boostId) => _client.from('boosts').update({'status': 'stopped'}).eq('id', boostId);
}

/// Today in India, where boosts run by the calendar day, whatever the phone's time zone.
DateTime indiaToday(DateTime now) {
  final india = now.toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime.utc(india.year, india.month, india.day);
}

String _day(DateTime day) => day.toIso8601String().substring(0, 10);
