import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Adults only: signup already asks people to confirm they are 18 or older.
enum AgeRange {
  from18To24('18_24'),
  from25To34('25_34'),
  from35To44('35_44'),
  from45To54('45_54'),
  from55('55_plus');

  const AgeRange(this.code);

  /// As the demographics table stores it.
  final String code;
}

enum Gender { woman, man, other }

/// The optional age range and gender, used only to start a new person's feed (with the personalised-feed consent).
class Demographics {
  const Demographics({this.ageRange, this.gender});

  final AgeRange? ageRange;
  final Gender? gender;

  bool get isEmpty => ageRange == null && gender == null;
}

final demographicsRepositoryProvider =
    Provider<DemographicsRepository>((ref) => DemographicsRepository(Supabase.instance.client));

final myDemographicsProvider =
    FutureProvider.autoDispose<Demographics>((ref) => ref.watch(demographicsRepositoryProvider).load());

/// Reads and saves the signed-in person's own answers; nobody else can read them.
class DemographicsRepository {
  DemographicsRepository(this._client);

  final SupabaseClient _client;

  String get _me => _client.auth.currentUser!.id;

  Future<Demographics> load() async {
    final row = await _client.from('demographics').select('age_range, gender').eq('user_id', _me).maybeSingle();
    if (row == null) return const Demographics();
    return Demographics(
      ageRange: AgeRange.values.where((range) => range.code == row['age_range']).firstOrNull,
      gender: Gender.values.where((gender) => gender.name == row['gender']).firstOrNull,
    );
  }

  /// Skipping both questions keeps no row at all.
  Future<void> save(Demographics answers) async {
    if (answers.isEmpty) {
      await _client.from('demographics').delete().eq('user_id', _me);
      return;
    }
    await _client.from('demographics').upsert({
      'user_id': _me,
      'age_range': answers.ageRange?.code,
      'gender': answers.gender?.name,
    });
  }
}
