import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/auth/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The real Supabase auth client, with its event stream replaced by one the test drives.
class _ScriptedAuthClient extends GoTrueClient {
  _ScriptedAuthClient() : super(url: 'http://localhost', autoRefreshToken: false);

  final events = StreamController<AuthState>();

  @override
  Stream<AuthState> get onAuthStateChange => events.stream;
}

Session _sessionFor(String userId) => Session(
  accessToken: 'token',
  tokenType: 'bearer',
  user: User(
    id: userId,
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    createdAt: '2026-11-14T00:00:00Z',
  ),
);

void main() {
  test('changes fires on sign-in and sign-out, not on hourly token refreshes', () async {
    final client = _ScriptedAuthClient();
    final changes = <String?>[];
    final subscription = AuthService(client).changes.listen(changes.add);

    client.events
      ..add(AuthState(AuthChangeEvent.signedIn, _sessionFor('asha')))
      ..add(AuthState(AuthChangeEvent.tokenRefreshed, _sessionFor('asha')))
      ..add(AuthState(AuthChangeEvent.userUpdated, _sessionFor('asha')))
      ..add(AuthState(AuthChangeEvent.tokenRefreshed, _sessionFor('asha')))
      ..add(const AuthState(AuthChangeEvent.signedOut, null))
      ..add(AuthState(AuthChangeEvent.signedIn, _sessionFor('bilal')));
    await pumpEventQueue();

    expect(changes, hasLength(3), reason: 'Asha signs in, signs out, Bilal signs in');
    await subscription.cancel();
  });

  test('authChangesProvider tells listeners about a sign-in after the signed-out start', () async {
    // Supabase first reports the stored state (signed out here), then the sign-in. Both used to arrive as the same
    // empty value, which Riverpod drops as "no change", so the app stayed on the code screen after a correct code.
    final client = _ScriptedAuthClient();
    final container = ProviderContainer(overrides: [authServiceProvider.overrideWithValue(AuthService(client))]);
    addTearDown(container.dispose);
    var notified = 0;
    container.listen(authChangesProvider, (_, _) => notified++);

    client.events.add(const AuthState(AuthChangeEvent.initialSession, null));
    await pumpEventQueue();
    final afterStart = notified;
    client.events.add(AuthState(AuthChangeEvent.signedIn, _sessionFor('asha')));
    await pumpEventQueue();

    expect(notified, afterStart + 1);
  });
}
