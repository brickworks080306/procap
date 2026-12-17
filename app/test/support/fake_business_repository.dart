import 'package:procap/features/business/business_repository.dart';
import 'package:procap/features/verification/verification_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Stands in for business applications in widget tests.
class FakeBusinessRepository implements BusinessRepository {
  FakeBusinessRepository({this.latestApplication});

  BusinessApplication? latestApplication;

  /// While set, sending fails with this database error message (as submit_business_application raises it).
  String? submitError;

  /// Every application sent, in order.
  final List<NewBusinessApplication> submitted = [];

  @override
  Future<BusinessApplication?> latest() async => latestApplication;

  @override
  Future<void> submit({required String userId, required NewBusinessApplication application}) async {
    final error = submitError;
    if (error != null) throw PostgrestException(message: error);
    submitted.add(application);
    latestApplication = BusinessApplication(status: VerificationStatus.pending, legalName: application.legalName);
  }
}
