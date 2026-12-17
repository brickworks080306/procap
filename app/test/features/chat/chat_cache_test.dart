import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/preferences.dart';
import 'package:procap/features/auth/auth_service.dart';
import 'package:procap/features/chat/chat_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_auth_service.dart';

void main() {
  test('signing out removes every saved chat from the phone at once', () async {
    SharedPreferences.setMockInitialValues({
      'chat.${FakeAuthService.userId}.list': '[]',
      'chat.${FakeAuthService.userId}.messages.c1': '[{"body":"private"}]',
      'language': 'en',
    });
    final preferences = await SharedPreferences.getInstance();
    final auth = FakeAuthService(isSignedIn: true);
    final container = ProviderContainer(overrides: [
      authServiceProvider.overrideWithValue(auth),
      sharedPreferencesProvider.overrideWithValue(preferences),
    ]);
    addTearDown(container.dispose);
    container.listen(Provider((ref) => forgetChatsOnSignOut(ref)), (_, _) {});

    await auth.signOut();
    await Future<void>.delayed(Duration.zero);

    expect(preferences.getKeys(), {'language'});
  });
}
