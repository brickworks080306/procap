import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/paged_list.dart';
import '../profile/city.dart';

import '../auth/auth_service.dart';
import '../profile/profile_providers.dart';
import 'companies_repository.dart';

/// Companies in the reader's city, for the Network screen.
final cityCompaniesProvider = FutureProvider.autoDispose<List<Company>>((ref) async {
  final city = await ref.watch(myProfileProvider.selectAsync((profile) => profile?.city));
  if (city == null) return const [];
  return ref.watch(companiesRepositoryProvider).cityCompanies(city, limit: cityCompaniesShown);
});

final companyProvider =
    FutureProvider.autoDispose.family<Company?, String>((ref, companyId) => ref.watch(companiesRepositoryProvider).company(companyId));

final companyProjectsProvider = FutureProvider.autoDispose.family<List<CompanyProject>, String>(
    (ref, companyId) => ref.watch(companiesRepositoryProvider).projects(companyId));

final companyOffersProvider = FutureProvider.autoDispose.family<List<CompanyOffer>, String>(
    (ref, companyId) => ref.watch(companiesRepositoryProvider).runningOffers(companyId));

final contactRequestsProvider =
    FutureProvider.autoDispose<List<ContactRequest>>((ref) => ref.watch(companiesRepositoryProvider).myContactRequests());

final myAssociateStatusProvider = FutureProvider.autoDispose.family<AssociateStatus?, String>((ref, companyId) async {
  final userId = ref.watch(authServiceProvider).currentUserId;
  if (userId == null) return null;
  return ref.watch(companiesRepositoryProvider).myAssociateStatus(companyId, userId);
});

final isFollowingCompanyProvider = FutureProvider.autoDispose.family<bool, String>(
    (ref, companyId) => ref.watch(companiesRepositoryProvider).isFollowing(companyId));

/// The city directory's companies, by name.
final directoryCompaniesProvider =
    AsyncNotifierProvider.autoDispose.family<DirectoryCompaniesController, PagedList<Company>, City>(DirectoryCompaniesController.new);

class DirectoryCompaniesController extends PagedListController<Company> {
  DirectoryCompaniesController(this.city);

  final City city;

  @override
  int get pageSize => directoryPageSize;

  @override
  Future<List<Company>> fetchPage(Company? after) => ref.read(companiesRepositoryProvider).cityCompanies(city, after: after);
}

/// The city directory's projects, newest first.
final directoryProjectsProvider =
    AsyncNotifierProvider.autoDispose.family<DirectoryProjectsController, PagedList<CityProject>, City>(DirectoryProjectsController.new);

class DirectoryProjectsController extends PagedListController<CityProject> {
  DirectoryProjectsController(this.city);

  final City city;

  @override
  int get pageSize => directoryPageSize;

  @override
  Future<List<CityProject>> fetchPage(CityProject? after) => ref.read(companiesRepositoryProvider).cityProjects(city, after: after);
}
