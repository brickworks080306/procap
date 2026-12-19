import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../profile/city.dart';
import '../../core/time_cursor.dart';
import '../../core/ignore_duplicate.dart';

final companiesRepositoryProvider = Provider<CompaniesRepository>((ref) => CompaniesRepository(Supabase.instance.client));

/// How many companies the Network screen shows for the reader's city; Explore cities (Task 5.5) will list them all.
const cityCompaniesShown = 10;

/// Companies and projects per page of the city directory.
const directoryPageSize = 20;

/// How many of a company's projects its page shows, newest first.
const companyProjectsShown = 50;

/// A developer company's page, as associates see it.
class Company {
  const Company({required this.id, required this.name, required this.city, this.logoUrl, this.about, this.followerCount = 0});

  final String id;
  final String name;
  final City city;
  final String? logoUrl;
  final String? about;
  final int followerCount;
}

/// One of a company's projects.
class CompanyProject {
  const CompanyProject({required this.id, required this.name, this.locality, this.description});

  final String id;
  final String name;
  final String? locality;
  final String? description;
}

/// A project in the city directory, with the company building it.
class CityProject {
  const CityProject({
    required this.id,
    required this.name,
    this.locality,
    required this.companyId,
    required this.companyName,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? locality;
  final String companyId;
  final String companyName;

  /// The directory's order (newest first) and its cursor.
  final DateTime createdAt;
}

/// What an offer asks of associates.
enum OfferKind { incentive, target }

/// The reader's link with a company as its hired associate. Only [active] associates opt in to its offers.
enum AssociateStatus { invited, applied, active, ended }

/// An incentive scheme or a target a company is running; [optedIn] says whether the reader said "I'm in".
class CompanyOffer {
  const CompanyOffer({
    required this.id,
    required this.kind,
    required this.title,
    this.details,
    required this.startsOn,
    required this.endsOn,
    this.optedIn = false,
  });

  final String id;
  final OfferKind kind;
  final String title;
  final String? details;
  final DateTime startsOn;
  final DateTime endsOn;
  final bool optedIn;
}

/// A company's request to contact the reader, carrying its offer.
class ContactRequest {
  const ContactRequest({required this.id, required this.companyName, this.logoUrl, required this.message});

  final String id;
  final String companyName;
  final String? logoUrl;
  final String message;
}

/// Company pages and following them. Companies are created and edited on the web; the app only reads and follows.
class CompaniesRepository {
  CompaniesRepository(this._client);

  final SupabaseClient _client;

  Company _company(Map<String, dynamic> row) {
    final logoPath = row['logo_path'] as String?;
    return Company(
      id: row['id'] as String,
      name: row['name'] as String,
      city: City.values.asNameMap()[row['city']] ?? City.other,
      logoUrl: logoPath == null ? null : _client.storage.from('company-logos').getPublicUrl(logoPath),
      about: row['about'] as String?,
      followerCount: row['follower_count'] as int,
    );
  }

  static const _columns = 'id, name, city, logo_path, about, follower_count';

  /// Companies in [city], by name, [limit] at a time, after [after].
  Future<List<Company>> cityCompanies(City city, {Company? after, int limit = directoryPageSize}) async {
    var query = _client.from('companies').select(_columns).eq('city', city.name);
    if (after != null) {
      // Quoted, so a name with a comma or bracket cannot break the filter.
      final name = '"${after.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
      query = query.or('name.gt.$name,and(name.eq.$name,id.gt.${after.id})');
    }
    // supabase-dart sorts newest-first unless told otherwise: names go A to Z.
    final rows = await query.order('name', ascending: true).order('id', ascending: true).limit(limit);
    return [for (final row in rows) _company(row)];
  }

  /// Projects of companies in [city], newest first, [directoryPageSize] at a time, after [after].
  /// ponytail: walks every city's newest projects and keeps [city]'s; add a city column to projects if that grows slow.
  Future<List<CityProject>> cityProjects(City city, {CityProject? after}) async {
    final query = _client
        .from('company_projects')
        .select('id, name, locality, created_at, company:companies!inner(id, name, city)')
        .eq('company.city', city.name);
    final rows = await query.pageByTime(afterTime: after?.createdAt, afterId: after?.id, limit: directoryPageSize);
    return [
      for (final row in rows)
        CityProject(
          id: row['id'] as String,
          name: row['name'] as String,
          locality: row['locality'] as String?,
          companyId: (row['company'] as Map<String, dynamic>)['id'] as String,
          companyName: (row['company'] as Map<String, dynamic>)['name'] as String,
          createdAt: DateTime.parse(row['created_at'] as String),
        ),
    ];
  }

  /// The company, or null if it no longer exists.
  Future<Company?> company(String companyId) async {
    final row = await _client.from('companies').select(_columns).eq('id', companyId).maybeSingle();
    return row == null ? null : _company(row);
  }

  Future<List<CompanyProject>> projects(String companyId) async {
    final rows = await _client
        .from('company_projects')
        .select('id, name, locality, description')
        .eq('company_id', companyId)
        .order('created_at', ascending: false)
        .order('id')
        .limit(companyProjectsShown);
    return [
      for (final row in rows)
        CompanyProject(
          id: row['id'] as String,
          name: row['name'] as String,
          locality: row['locality'] as String?,
          description: row['description'] as String?,
        ),
    ];
  }

  /// The company's offers running today, each marked with whether the reader is in. Showing them counts as viewing
  /// them (once per person; the database keeps the counts the company sees).
  Future<List<CompanyOffer>> runningOffers(String companyId) async {
    // Associates see only running offers anyway; the dates also keep a company's own staff to the running ones.
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await _client
        .from('company_offers')
        .select('id, kind, title, details, starts_on, ends_on, my_opt_in:offer_opt_ins(user_id), my_view:offer_views(user_id)')
        .eq('company_id', companyId)
        .lte('starts_on', today)
        .gte('ends_on', today)
        .order('starts_on', ascending: false)
        .order('id')
        .limit(companyProjectsShown);
    final unseen = [for (final row in rows) if ((row['my_view'] as List<dynamic>).isEmpty) {'offer_id': row['id']}];
    if (unseen.isNotEmpty) await _client.from('offer_views').insert(unseen);
    return [
      for (final row in rows)
        CompanyOffer(
          id: row['id'] as String,
          kind: OfferKind.values.byName(row['kind'] as String),
          title: row['title'] as String,
          details: row['details'] as String?,
          startsOn: DateTime.parse(row['starts_on'] as String),
          endsOn: DateTime.parse(row['ends_on'] as String),
          optedIn: (row['my_opt_in'] as List<dynamic>).isNotEmpty,
        ),
    ];
  }

  Future<void> optIn(String offerId) async {
    await ignoreDuplicate(_client.from('offer_opt_ins').insert({'offer_id': offerId}));
  }

  Future<void> optOut(String offerId, String userId) =>
      _client.from('offer_opt_ins').delete().eq('offer_id', offerId).eq('user_id', userId);

  /// The reader's link with [companyId], or null if there has never been one. Staff read other people's links too,
  /// so the query names the reader.
  Future<AssociateStatus?> myAssociateStatus(String companyId, String userId) async {
    final row = await _client
        .from('company_associates')
        .select('status')
        .eq('company_id', companyId)
        .eq('user_id', userId)
        .maybeSingle();
    return switch (row?['status']) {
      final String status => AssociateStatus.values.byName(status),
      _ => null,
    };
  }

  /// Asks to work with the company, or accepts its invite. Returns the new status.
  Future<AssociateStatus> joinCompany(String companyId) async =>
      AssociateStatus.values.byName(await _client.rpc<String>('join_company', params: {'company': companyId}));

  /// Leaves the company, takes back a request or declines an invite.
  Future<void> leaveCompany(String companyId) => _client.rpc<void>('leave_company', params: {'company': companyId});

  /// Companies' open requests to contact the reader, newest first.
  Future<List<ContactRequest>> myContactRequests() async {
    final rows = await _client.rpc<List<dynamic>>('my_contact_requests');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        ContactRequest(
          id: row['request_id'] as String,
          companyName: row['company_name'] as String,
          logoUrl: switch (row['logo_path']) {
            final String path => _client.storage.from('company-logos').getPublicUrl(path),
            _ => null,
          },
          message: row['message'] as String,
        ),
    ];
  }

  /// Opens the chat with the person who sent the request, starting with the offer. Returns the chat's id.
  Future<String> acceptContactRequest(String requestId) =>
      _client.rpc<String>('accept_contact_request', params: {'request': requestId});

  Future<void> declineContactRequest(String requestId) =>
      _client.rpc<void>('decline_contact_request', params: {'request': requestId});

  /// People read only their own follows, so this asks about the reader.
  Future<bool> isFollowing(String companyId) async =>
      (await _client.from('company_follows').select('company_id').eq('company_id', companyId).maybeSingle()) != null;

  Future<void> follow(String companyId) async {
    await ignoreDuplicate(_client.from('company_follows').insert({'company_id': companyId}));
  }

  /// [userId] is the reader: the delete is limited to their own follow by the database too.
  Future<void> unfollow(String companyId, String userId) =>
      _client.from('company_follows').delete().eq('company_id', companyId).eq('user_id', userId);
}
