import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'consent_kind.dart';

final consentRepositoryProvider = Provider<ConsentRepository>((ref) => ConsentRepository(Supabase.instance.client));

/// Reads and records the signed-in person's consent choices. History is append-only in the database.
class ConsentRepository {
  ConsentRepository(this._client);

  final SupabaseClient _client;

  /// The current choice for each kind the person has ever answered. Unanswered kinds are missing (treated as no).
  Future<Map<ConsentKind, bool>> currentChoices() async {
    final rows = await _client.from('my_consents').select('kind, granted');
    return {
      for (final row in rows)
        for (final kind in ConsentKind.values)
          if (kind.code == row['kind']) kind: row['granted'] == true,
    };
  }

  /// Whether the person's current choice for [kind] is yes, given under notice [noticeVersion] or a later one.
  Future<bool> allowsSince(ConsentKind kind, String noticeVersion) async {
    final row = await _client
        .from('my_consents')
        .select('granted')
        .eq('kind', kind.code)
        .gte('notice_version', noticeVersion)
        .maybeSingle();
    return row?['granted'] == true;
  }

  /// Records each choice as a new row against the current notice version.
  Future<void> record(Map<ConsentKind, bool> choices) => _client.from('consents').insert([
        for (final MapEntry(key: kind, value: granted) in choices.entries)
          {'kind': kind.code, 'granted': granted, 'notice_version': consentNoticeVersion},
      ]);
}
