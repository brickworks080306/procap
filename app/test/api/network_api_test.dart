// Connections and follows through the app's repository against the local Supabase.
@Tags(['api'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/network/connections_repository.dart';
import 'package:procap/features/profile/profile_repository.dart';

import 'package:procap/features/chat/chat_repository.dart';
import 'package:procap/features/companies/companies_repository.dart';
import 'package:procap/features/friends_map/friends_map_repository.dart';
import 'package:procap/features/portfolio/portfolio_repository.dart';
import 'package:procap/features/profile/city.dart';

import 'test_people.dart';

void main() {
  test('a request is accepted and both people appear in each other\'s lists; suggestions leave them out', () async {
    final asha = await signUp('AshaNetwork');
    final ravi = await signUp('RaviNetwork');
    final ashaNetwork = ConnectionsRepository(asha.client);
    final raviNetwork = ConnectionsRepository(ravi.client);

    expect((await ashaNetwork.suggestions()).map((person) => person.id), contains(ravi.id));
    expect(await ashaNetwork.request(ravi.id), ConnectionStatus.requested);
    expect((await ashaNetwork.suggestions()).map((person) => person.id), isNot(contains(ravi.id)));

    expect((await raviNetwork.requests()).single.fullName, 'AshaNetwork');
    await raviNetwork.accept(asha.id);

    expect((await ashaNetwork.connections()).single.id, ravi.id);
    expect((await raviNetwork.connections()).single.id, asha.id);
    expect(await ashaNetwork.status(ravi.id), ConnectionStatus.connected);
    expect((await ProfileRepository(asha.client).figures(asha.id)).connections, 1, reason: 'the card counts the connection');

    expect(await ashaNetwork.follow(ravi.id), FollowStatus.following);
    expect(await ashaNetwork.follow(ravi.id), FollowStatus.following, reason: 'a retry is not an error');
    await ashaNetwork.unfollow(ravi.id);
    expect(await ashaNetwork.followStatus(ravi.id), FollowStatus.none);
  });

  test('following a private account asks first; approving makes a follower', () async {
    final asha = await signUp('AshaPrivate');
    final ravi = await signUp('RaviPrivate');
    await ProfileRepository(ravi.client).setPrivateAccount(ravi.id, true);
    final ashaNetwork = ConnectionsRepository(asha.client);
    final raviNetwork = ConnectionsRepository(ravi.client);

    expect(await ashaNetwork.follow(ravi.id), FollowStatus.requested);
    expect(await ashaNetwork.canSeeContent(ravi.id), isFalse, reason: 'the lock shows until Ravi says yes');
    expect((await raviNetwork.followRequests()).single.fullName, 'AshaPrivate');
    await raviNetwork.approveFollowRequest(asha.id);
    expect(await ashaNetwork.followStatus(ravi.id), FollowStatus.following);
    expect(await raviNetwork.followRequests(), isEmpty);
    expect(await ashaNetwork.canSeeContent(ravi.id), isTrue);
  });

  test('anyone sees the Followers and Following lists and counts of a profile', () async {
    final asha = await signUp('AshaFollows');
    final ravi = await signUp('RaviFollows');
    await ConnectionsRepository(asha.client).follow(ravi.id);

    final ashaFollowing = await ConnectionsRepository(ravi.client).follows(asha.id, followers: false);
    expect(ashaFollowing.single.fullName, 'RaviFollows', reason: 'Ravi sees whom Asha follows');
    expect(await ConnectionsRepository(ravi.client).follows(asha.id, followers: false, after: ashaFollowing.single), isEmpty);
    expect((await ConnectionsRepository(asha.client).follows(ravi.id, followers: true)).single.id, asha.id);

    expect(await ConnectionsRepository(asha.client).followCounts(ravi.id), (followers: 1, following: 0),
        reason: "anyone can see the counts on someone else's profile");
  });

  test('a profile comes with its share code, for share cards and invite links', () async {
    final asha = await signUp('AshaShare');
    final profile = await ProfileRepository(asha.client).fetchProfile(asha.id);
    expect(profile?.shareCode, matches(RegExp(r'^[a-hj-km-np-z2-9]{8}$')));
  });

  test('a company in my city shows on its page with projects, and following it counts', () async {
    final asha = await signUp('AshaCompany');
    final company = (await admin.from('companies').insert({'name': 'API Homes', 'city': 'jaipur'}).select('id').single())['id'] as String;
    addTearDown(() => admin.from('companies').delete().eq('id', company));
    await admin.from('company_projects').insert({'company_id': company, 'name': 'API Enclave', 'locality': 'Tonk Road'});
    final repository = CompaniesRepository(asha.client);

    expect((await repository.cityCompanies(City.jaipur)).map((found) => found.id), contains(company));
    expect((await repository.projects(company)).single.name, 'API Enclave');
    expect(await repository.isFollowing(company), isFalse);

    await repository.follow(company);
    await repository.follow(company); // a double tap
    expect(await repository.isFollowing(company), isTrue);
    expect((await repository.company(company))?.followerCount, 1);

    await repository.unfollow(company, asha.id);
    expect(await repository.isFollowing(company), isFalse);
    expect((await repository.company(company))?.followerCount, 0);
  });

  test('a running offer counts each person\'s view once, and I\'m in can be taken back', () async {
    final asha = await signUp('AshaOffer');
    final company = (await admin.from('companies').insert({'name': 'Offer Homes', 'city': 'jaipur'}).select('id').single())['id'] as String;
    addTearDown(() => admin.from('companies').delete().eq('id', company));
    final today = DateTime.now();
    String day(int offset) => today.add(Duration(days: offset)).toIso8601String().substring(0, 10);
    await admin.from('company_offers').insert([
      {'company_id': company, 'kind': 'incentive', 'title': 'Running', 'starts_on': day(-1), 'ends_on': day(10)},
      {'company_id': company, 'kind': 'target', 'title': 'Later', 'starts_on': day(20), 'ends_on': day(30)},
    ]);
    final repository = CompaniesRepository(asha.client);

    final offers = await repository.runningOffers(company);
    expect(offers.map((offer) => offer.title), ['Running']);
    await repository.runningOffers(company); // seen again
    await repository.optIn(offers.single.id);
    await repository.optIn(offers.single.id); // a double tap
    expect((await repository.runningOffers(company)).single.optedIn, isTrue);

    final counts = await admin.from('company_offers').select('view_count, opt_in_count').eq('id', offers.single.id).single();
    expect((counts['view_count'], counts['opt_in_count']), (1, 1));

    await repository.optOut(offers.single.id, asha.id);
    expect((await repository.runningOffers(company)).single.optedIn, isFalse);
  });

  test('a company\'s contact request reaches the associate, and accepting opens a chat that starts with the offer', () async {
    final recruiter = await signUp('RaviRecruiter');
    final asha = await signUp('AshaFindable');
    final company = (await admin.from('companies').insert({'name': 'Request Homes', 'city': 'jaipur'}).select('id').single())['id'] as String;
    addTearDown(() => admin.from('companies').delete().eq('id', company));
    await admin.from('company_members').insert({'company_id': company, 'user_id': recruiter.id, 'role': 'editor'});
    await admin.from('consents').insert({'user_id': asha.id, 'kind': 'recruiter_visibility', 'granted': true, 'notice_version': '2026-11-13'});

    await recruiter.client.rpc<String>('send_contact_request',
        params: {'company': company, 'person': asha.id, 'message': 'Join our sales team: 2% on every plot'});
    final repository = CompaniesRepository(asha.client);
    final request = (await repository.myContactRequests()).single;
    expect((request.companyName, request.message), ('Request Homes', 'Join our sales team: 2% on every plot'));

    final chatId = await repository.acceptContactRequest(request.id);
    final messages = await ChatRepository(asha.client).fetchMessages(chatId);
    expect((messages.single.body, messages.single.senderId), ('Join our sales team: 2% on every plot', recruiter.id));
    expect(await repository.myContactRequests(), isEmpty);
  });

  test('the city directory pages companies by name (any name) and lists the city\'s projects only', () async {
    final asha = await signUp('AshaExplore');
    final companies = await admin.from('companies').insert([
      {'name': 'Bhiwadi, "Best" (Homes)', 'city': 'bhiwadi'},
      {'name': 'Bhiwadi Zenith', 'city': 'bhiwadi'},
      {'name': 'Elsewhere Homes', 'city': 'kota'},
    ]).select('id, name');
    addTearDown(() => admin.from('companies').delete().inFilter('id', [for (final row in companies) row['id']]));
    String idOf(String name) => companies.firstWhere((row) => row['name'] == name)['id'] as String;
    await admin.from('company_projects').insert([
      {'company_id': idOf('Bhiwadi Zenith'), 'name': 'Zenith Towers'},
      {'company_id': idOf('Elsewhere Homes'), 'name': 'Kota Heights'},
    ]);
    final repository = CompaniesRepository(asha.client);

    // The database's English collation ignores punctuation, so "Zenith" comes before ", "Best"".
    final first = await repository.cityCompanies(City.bhiwadi, limit: 1);
    expect(first.single.name, 'Bhiwadi Zenith');
    final second = await repository.cityCompanies(City.bhiwadi, after: first.single, limit: 1);
    expect(second.single.name, 'Bhiwadi, "Best" (Homes)');
    expect(await repository.cityCompanies(City.bhiwadi, after: second.single, limit: 1), isEmpty);

    final projects = await repository.cityProjects(City.bhiwadi);
    expect(projects.map((project) => (project.name, project.companyName)), [('Zenith Towers', 'Bhiwadi Zenith')]);
  });

  test('a portfolio pages 20 at a time, others read it, and only its owner removes from it', () async {
    final asha = await signUp('AshaPortfolio');
    final ravi = await signUp('RaviPortfolio');
    final mine = PortfolioRepository(asha.client);
    for (var n = 1; n <= 21; n++) {
      await mine.add(kind: PortfolioKind.project, title: 'Project $n', year: 2020);
    }

    final theirs = PortfolioRepository(ravi.client);
    final first = await theirs.items(asha.id);
    expect(first, hasLength(20));
    expect(first.first.title, 'Project 21', reason: 'newest first');
    final second = await theirs.items(asha.id, after: first.last);
    expect(second.map((item) => item.title), ['Project 1']);

    await theirs.remove(second.single.id);
    expect(await mine.items(asha.id, after: first.last), hasLength(1), reason: 'someone else cannot remove it');
    await mine.remove(second.single.id);
    expect(await mine.items(asha.id, after: first.last), isEmpty);
  });

  test('a connection sees a rounded area on the friends map, until it is hidden from them', () async {
    final asha = await signUp('AshaMap');
    final ravi = await signUp('RaviMap');
    await ConnectionsRepository(asha.client).request(ravi.id);
    await ConnectionsRepository(ravi.client).accept(asha.id);
    await admin.from('consents').insert({'user_id': asha.id, 'kind': 'location', 'granted': true, 'notice_version': '2026-11-13'});

    await FriendsMapRepository(asha.client).setMyArea(26.912434, 75.787270);
    final seen = (await FriendsMapRepository(ravi.client).friendsOnMap()).single;
    expect((seen.fullName, seen.lat, seen.lng), ('AshaMap', 26.91, 75.79));

    await FriendsMapRepository(asha.client).hideFrom(ravi.id, hide: true);
    expect(await FriendsMapRepository(ravi.client).friendsOnMap(), isEmpty);
  });
}
