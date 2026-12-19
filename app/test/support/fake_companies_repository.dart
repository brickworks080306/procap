import 'package:procap/features/companies/companies_repository.dart';
import 'package:procap/features/profile/city.dart';

/// Company pages in memory, for tests; following updates the follower count like the database's trigger.
class FakeCompaniesRepository implements CompaniesRepository {
  FakeCompaniesRepository({
    List<Company>? companies,
    Map<String, List<CompanyProject>>? projects,
    Map<String, List<CompanyOffer>>? offers,
    List<ContactRequest>? contactRequests,
  }) : companyList = companies ?? [],
       projectLists = projects ?? {},
       offerLists = offers ?? {},
       contactRequestList = contactRequests ?? [];

  final List<Company> companyList;
  final Map<String, List<CompanyProject>> projectLists;
  final Map<String, List<CompanyOffer>> offerLists;
  final Set<String> following = {};
  final Set<String> viewedOffers = {};
  final Set<String> optedIn = {};
  final Map<String, AssociateStatus> associateStatus = {};
  final List<ContactRequest> contactRequestList;
  final List<String> accepted = [];
  final List<String> declined = [];

  @override
  Future<List<Company>> cityCompanies(City city, {Company? after, int limit = directoryPageSize}) async {
    final inCity = companyList.where((company) => company.city == city).toList()
      ..sort((a, b) => a.name == b.name ? a.id.compareTo(b.id) : a.name.compareTo(b.name));
    final start = after == null ? 0 : inCity.indexWhere((company) => company.id == after.id) + 1;
    return inCity.skip(start).take(limit).toList();
  }

  /// Projects for the city directory, newest first as given.
  final List<CityProject> cityProjectList = [];

  @override
  Future<List<CityProject>> cityProjects(City city, {CityProject? after}) async {
    final start = after == null ? 0 : cityProjectList.indexWhere((project) => project.id == after.id) + 1;
    return cityProjectList.skip(start).take(directoryPageSize).toList();
  }

  @override
  Future<Company?> company(String companyId) async {
    final found = companyList.where((company) => company.id == companyId).firstOrNull;
    if (found == null) return null;
    return Company(
      id: found.id,
      name: found.name,
      city: found.city,
      logoUrl: found.logoUrl,
      about: found.about,
      followerCount: found.followerCount + (following.contains(companyId) ? 1 : 0),
    );
  }

  @override
  Future<List<CompanyProject>> projects(String companyId) async => projectLists[companyId] ?? const [];

  @override
  Future<List<CompanyOffer>> runningOffers(String companyId) async {
    final offers = offerLists[companyId] ?? const [];
    viewedOffers.addAll(offers.map((offer) => offer.id));
    return [
      for (final offer in offers)
        CompanyOffer(
          id: offer.id,
          kind: offer.kind,
          title: offer.title,
          details: offer.details,
          startsOn: offer.startsOn,
          endsOn: offer.endsOn,
          optedIn: optedIn.contains(offer.id),
        ),
    ];
  }

  @override
  Future<void> optIn(String offerId) async => optedIn.add(offerId);

  @override
  Future<void> optOut(String offerId, String userId) async => optedIn.remove(offerId);

  @override
  Future<AssociateStatus?> myAssociateStatus(String companyId, String userId) async => associateStatus[companyId];

  /// Like the database: accepting an invite makes an associate; otherwise it is a request to join.
  @override
  Future<AssociateStatus> joinCompany(String companyId) async => associateStatus[companyId] =
      switch (associateStatus[companyId]) {
        AssociateStatus.invited || AssociateStatus.active => AssociateStatus.active,
        _ => AssociateStatus.applied,
      };

  @override
  Future<void> leaveCompany(String companyId) async => associateStatus[companyId] = AssociateStatus.ended;

  @override
  Future<List<ContactRequest>> myContactRequests() async =>
      contactRequestList.where((request) => !accepted.contains(request.id) && !declined.contains(request.id)).toList();

  /// Each accepted request opens the chat `chat-<request id>`.
  @override
  Future<String> acceptContactRequest(String requestId) async {
    accepted.add(requestId);
    return 'chat-$requestId';
  }

  @override
  Future<void> declineContactRequest(String requestId) async => declined.add(requestId);

  @override
  Future<bool> isFollowing(String companyId) async => following.contains(companyId);

  @override
  Future<void> follow(String companyId) async => following.add(companyId);

  @override
  Future<void> unfollow(String companyId, String userId) async => following.remove(companyId);
}
