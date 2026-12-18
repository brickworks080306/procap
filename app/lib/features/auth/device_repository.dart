import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/random_uuid.dart';

final deviceRepositoryProvider = Provider<DeviceRepository>((ref) => DeviceRepository(Supabase.instance.client));

/// Records the phones each account signs in on. Several accounts may share a phone (decided 2026-12-18).
class DeviceRepository {
  DeviceRepository(this._client);

  final SupabaseClient _client;

  static const _storage = FlutterSecureStorage();
  static const _deviceIdKey = 'device_id';

  /// Registers this phone for the signed-in person.
  Future<void> register() async {
    // The browser demo (README, built with DEMO_BUILD=true) has no phone to bind. Other builds always bind, web too.
    if (const bool.fromEnvironment('DEMO_BUILD')) return;
    await _client.rpc<void>('register_device', params: {
      'device_id': await _deviceId(),
      'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
    });
  }

  /// This install's id, created on first use and kept in secure storage.
  // shortcut: the id resets if the app is uninstalled on Android; add Play Integrity if fake accounts appear.
  Future<String> _deviceId() async {
    final saved = await _storage.read(key: _deviceIdKey);
    if (saved != null && isDeviceId(saved)) return saved;
    final created = randomUuid();
    await _storage.write(key: _deviceIdKey, value: created);
    return created;
  }
}

bool isDeviceId(String value) =>
    RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(value);
