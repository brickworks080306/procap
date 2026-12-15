import 'dart:typed_data';

import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';
import 'package:procap/features/profile/profile_repository.dart';

import 'fake_auth_service.dart';

/// Stands in for the Supabase profiles table and photo storage in widget tests.
class FakeProfileRepository implements ProfileRepository {
  /// With [profileExists], the signed-in test person already has [defaultProfile].
  FakeProfileRepository({bool profileExists = false}) {
    if (profileExists) profiles[FakeAuthService.userId] = defaultProfile;
  }

  static const defaultProfile = Profile(id: FakeAuthService.userId, fullName: 'Asha Sharma', city: City.jaipur, shareCode: 'ab3cd4ef');

  /// Profiles by person id, as the database would hold them.
  final Map<String, Profile> profiles = {};

  /// When set, the next createProfile call fails with this error.
  Object? createError;

  /// While set, every hasProfile call fails with this error.
  Object? hasProfileError;

  /// How many times the app asked whether a profile exists.
  int hasProfileCalls = 0;

  /// What [figures] answers for the signed-in person.
  ProfileFigures figuresToReturn = (posts: 0, answers: 0, connections: 0);

  @override
  Future<ProfileFigures> figures(String userId) async => figuresToReturn;

  /// What the Private account switch last saved.
  bool? privateAccountSaved;

  @override
  Future<void> setPrivateAccount(String userId, bool private) async => privateAccountSaved = private;

  NewProfile? createdProfile;
  Uint8List? uploadedPhoto;

  @override
  Future<bool> hasProfile(String userId) async {
    hasProfileCalls++;
    final error = hasProfileError;
    if (error != null) throw error;
    return profiles.containsKey(userId);
  }

  @override
  Future<void> createProfile(String userId, NewProfile profile) async {
    final error = createError;
    if (error != null) {
      createError = null;
      throw error;
    }
    createdProfile = profile;
    profiles[userId] = Profile(
      id: userId,
      fullName: profile.fullName,
      city: profile.city,
      companyName: profile.companyName,
      photoPath: profile.photoPath,
    );
  }

  @override
  Future<Profile?> fetchProfile(String userId) async => profiles[userId];

  @override
  Future<void> updateProfile(Profile profile) async => profiles[profile.id] = profile;

  /// Set when the person deleted their account (or to play an account deleted on another phone).
  DateTime? deletedAt;

  @override
  Future<void> deleteMyAccount() async => deletedAt = DateTime.now();

  @override
  Future<DateTime?> myAccountDeletedAt() async => deletedAt;

  @override
  Future<void> restoreMyAccount() async {
    deletedAt = null;
    profiles[FakeAuthService.userId] ??= defaultProfile;
  }

  @override
  Future<String> exportMyData() async => '{"profile":{"full_name":"Asha Sharma"}}';

  @override
  Future<String> uploadPhoto(String userId, Uint8List bytes) async {
    uploadedPhoto = bytes;
    return '$userId/avatar';
  }

  /// Widget tests have no network, so photos fall back to the person icon.
  @override
  Future<String> photoUrl(String photoPath) => Future.error(UnsupportedError('No network in widget tests'));
}
