import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/photo_picker.dart';
import 'city.dart';
import 'profile.dart';

/// How long a profile photo link works before a new one is needed.
const photoLinkLifetime = Duration(hours: 1);

final profileRepositoryProvider = Provider<ProfileRepository>((ref) => ProfileRepository(Supabase.instance.client));

/// What a person fills in during onboarding.
class NewProfile {
  const NewProfile({
    required this.fullName,
    required this.city,
    required this.preferredLanguage,
    required this.confirmedAdult,
    this.companyName,
    this.photoPath,
  });

  final String fullName;
  final City city;
  final String preferredLanguage;
  final bool confirmedAdult;
  final String? companyName;
  final String? photoPath;
}

/// The counts on your own credential card.
typedef ProfileFigures = ({int posts, int answers, int connections});

/// Reads and writes the signed-in person's profile. Access rules live in the database (row-level security).
class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<bool> hasProfile(String userId) async =>
      await _client.from('profiles').select('id').eq('id', userId).maybeSingle() != null;

  /// The profile with [userId], or null if it does not exist or was deleted.
  Future<Profile?> fetchProfile(String userId) async {
    final row = await _client.from('profiles').select(Profile.columns).eq('id', userId).maybeSingle();
    return row == null ? null : Profile.fromRow(row);
  }

  /// How many posts and answers [userId] wrote and how many people they are connected with. Each count reads only
  /// that person's own rows through an index (posts and answers by author, connections by either side).
  Future<ProfileFigures> figures(String userId) async {
    final counts = await Future.wait([
      // Their own posts, not those written for their company (the same as their Posts tab).
      _client.from('posts').select('id').eq('author_id', userId).isFilter('company_id', null).count(CountOption.exact),
      _client.from('answers').select('id').eq('author_id', userId).count(CountOption.exact),
      _client
          .from('connections')
          .select('requester_id')
          // Only accepted connections have a connected_at; status itself is hidden from the app, on purpose.
          .not('connected_at', 'is', null)
          .or('requester_id.eq.$userId,addressee_id.eq.$userId')
          .count(CountOption.exact),
    ]);
    return (posts: counts[0].count, answers: counts[1].count, connections: counts[2].count);
  }

  /// Saves the editable fields of the person's own profile.
  Future<void> updateProfile(Profile profile) => _client.from('profiles').update({
        'full_name': profile.fullName,
        'city': profile.city.name,
        'company_name': profile.companyName,
        'avatar_path': profile.photoPath,
        'skills': profile.skills,
        'education': profile.education,
        'experience_years': profile.experienceYears,
        'headline': profile.headline,
        'bio': profile.bio,
      }).eq('id', profile.id);

  /// Makes the person's own account private or public; going public lets in everyone who asked.
  Future<void> setPrivateAccount(String userId, bool private) =>
      _client.from('profiles').update({'private_account': private}).eq('id', userId);

  /// Deletes the signed-in person's account: hidden everywhere at once, restorable for 30 days, then removed for good.
  Future<void> deleteMyAccount() => _client.rpc<void>('delete_my_account');

  /// When the signed-in person's account was deleted (still restorable), or null.
  Future<DateTime?> myAccountDeletedAt() async {
    final deletedAt = await _client.rpc<String?>('my_account_deleted_at');
    return deletedAt == null ? null : DateTime.parse(deletedAt);
  }

  Future<void> restoreMyAccount() => _client.rpc<void>('restore_my_account');

  /// Everything the person has given ProCap, as JSON text (Download my data).
  Future<String> exportMyData() async => jsonEncode(await _client.rpc<Map<String, dynamic>>('export_my_data'));

  /// A short-lived link to a profile photo (the bucket is private). Valid for [photoLinkLifetime].
  Future<String> photoUrl(String photoPath) =>
      _client.storage.from('avatars').createSignedUrl(photoPath, photoLinkLifetime.inSeconds);

  /// Creates the profile. Returns normally if it already exists (for example, a retry after a dropped connection).
  Future<void> createProfile(String userId, NewProfile profile) async {
    try {
      await _client.from('profiles').insert({
        'id': userId,
        'full_name': profile.fullName,
        'city': profile.city.name,
        'company_name': profile.companyName,
        'avatar_path': profile.photoPath,
        'preferred_language': profile.preferredLanguage,
        'confirmed_adult': profile.confirmedAdult,
      });
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow; // 23505: unique violation, so the profile is already there.
    }
  }

  /// Uploads a profile photo into the person's own folder and returns its storage path.
  /// Throws [UnsupportedPhotoException] for anything but JPEG, PNG or WebP.
  Future<String> uploadPhoto(String userId, Uint8List bytes) async {
    final contentType = photoContentType(bytes);
    if (contentType == null) throw const UnsupportedPhotoException();
    final path = '$userId/avatar';
    await _client.storage
        .from('avatars')
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType, upsert: true));
    return path;
  }
}
