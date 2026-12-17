import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/photo_picker.dart';
import '../auth/auth_service.dart';
import '../verification/verification_repository.dart';

/// A developer company's request to be verified (Settings → Business account).
class BusinessApplication {
  const BusinessApplication({required this.status, required this.legalName, this.rejectionReason});

  factory BusinessApplication.fromRow(Map<String, dynamic> row) => BusinessApplication(
        status: VerificationStatus.values.byName(row['status'] as String),
        legalName: row['legal_name'] as String,
        rejectionReason: row['rejection_reason'] as String?,
      );

  final VerificationStatus status;
  final String legalName;
  final String? rejectionReason;
}

/// What the company sends. Checked again by submit_business_application() in the database.
class NewBusinessApplication {
  const NewBusinessApplication({
    required this.legalName,
    required this.city,
    required this.gstNumber,
    required this.reraNumber,
    required this.reraDocument,
    required this.registeredAddress,
    required this.operatingAddress,
    required this.ownerName,
    required this.ownerPhone,
    required this.email,
  });

  final String legalName;
  final String city;
  final String gstNumber;
  final String reraNumber;
  final Uint8List reraDocument;
  final String registeredAddress;
  final String? operatingAddress;
  final String ownerName;
  final String ownerPhone;
  final String email;
}

final businessRepositoryProvider = Provider<BusinessRepository>((ref) => BusinessRepository(Supabase.instance.client));

/// The signed-in person's latest business application, or null if they never sent one.
final latestBusinessApplicationProvider = FutureProvider<BusinessApplication?>((ref) {
  ref.watch(authChangesProvider);
  return ref.watch(businessRepositoryProvider).latest();
});

/// Sends business applications. Verifiers review them in the admin panel.
class BusinessRepository {
  BusinessRepository(this._client);

  final SupabaseClient _client;

  Future<BusinessApplication?> latest() async {
    final row = await _client
        .from('business_applications')
        .select('status, legal_name, rejection_reason')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : BusinessApplication.fromRow(row);
  }

  /// Uploads the RERA registration photo into the person's own folder, then sends the application.
  Future<void> submit({required String userId, required NewBusinessApplication application}) async {
    final contentType = photoContentType(application.reraDocument);
    if (contentType == null) throw const UnsupportedPhotoException();
    // A new file each time, so an earlier application keeps the photo it was judged on.
    final path = '$userId/rera-${DateTime.now().toUtc().millisecondsSinceEpoch}';
    await _client.storage
        .from('business-documents')
        .uploadBinary(path, application.reraDocument, fileOptions: FileOptions(contentType: contentType));
    await _client.rpc<int>('submit_business_application', params: {
      'legal_name': application.legalName,
      'city': application.city,
      'gst_number': application.gstNumber,
      'rera_number': application.reraNumber,
      'rera_document_path': path,
      'registered_address': application.registeredAddress,
      'operating_address': application.operatingAddress,
      'owner_name': application.ownerName,
      'owner_phone': application.ownerPhone,
      'email': application.email,
    });
  }
}
