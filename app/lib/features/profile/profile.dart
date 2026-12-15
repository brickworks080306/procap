import 'city.dart';

/// A person's public profile, as other signed-in people see it.
/// Private columns (preferred_language, confirmed_adult, deleted_at) are never read into it.
class Profile {
  const Profile({
    required this.id,
    required this.fullName,
    required this.city,
    this.companyName,
    this.photoPath,
    this.skills = const [],
    this.education,
    this.experienceYears,
    this.shareCode,
    this.verified = false,
    this.headline,
    this.bio,
    this.privateAccount = false,
  });

  /// The columns to select for a [Profile]; nothing private.
  static const columns = 'id, full_name, city, company_name, avatar_path, skills, education, experience_years, share_code, verified, headline, bio, private_account';

  factory Profile.fromRow(Map<String, dynamic> row) => Profile(
        id: row['id'] as String,
        fullName: row['full_name'] as String,
        city: City.values.byName(row['city'] as String),
        companyName: row['company_name'] as String?,
        photoPath: row['avatar_path'] as String?,
        skills: (row['skills'] as List<dynamic>).cast<String>(),
        education: row['education'] as String?,
        experienceYears: row['experience_years'] as int?,
        shareCode: row['share_code'] as String?,
        verified: row['verified'] as bool? ?? false,
        headline: row['headline'] as String?,
        bio: row['bio'] as String?,
        privateAccount: row['private_account'] as bool? ?? false,
      );

  final String id;
  final String fullName;
  final City city;
  final String? companyName;
  final String? photoPath;
  final List<String> skills;
  final String? education;
  final int? experienceYears;

  /// Carried by the person's share links: opens their public profile and says who invited a new person.
  final String? shareCode;

  /// Their RERA registration was checked by our team (the verified tick).
  final bool verified;

  /// One line under the name on the credential card, such as "Residential broker · Jaipur". At most 60 characters.
  final String? headline;

  /// A few lines about themselves. At most 300 characters.
  final String? bio;

  /// Only followers and connections see their posts, portfolio, tours and follower lists, like a private Instagram.
  final bool privateAccount;
}
