import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/random_uuid.dart';
import 'package:procap/features/auth/device_repository.dart';

import '../../support/fake_consent_repository.dart';
import '../../support/fake_device_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  testWidgets('the phone is registered during first-run setup', (tester) async {
    final devices = FakeDeviceRepository();
    await pumpProCapApp(tester, devices: devices, consents: FakeConsentRepository(), profiles: FakeProfileRepository());

    expect(devices.registerCalls, 1);
    expect(find.text('Your privacy'), findsOneWidget);
  });

  group('device id', () {
    test('is a version-4 UUID that the database accepts', () {
      for (var i = 0; i < 200; i++) {
        expect(isDeviceId(randomUuid()), isTrue);
      }
    });

    test('ids do not repeat', () {
      final ids = {for (var i = 0; i < 1000; i++) randomUuid()};
      expect(ids, hasLength(1000));
    });

    test('version and variant bits are set even when the random bytes are all ones or all zeros', () {
      expect(isDeviceId(randomUuid(_FixedRandom(255))), isTrue);
      expect(isDeviceId(randomUuid(_FixedRandom(0))), isTrue);
    });

    test('rejects anything else', () {
      for (final value in [
        '',
        'not-an-id',
        '11111111-1111-1111-8111-111111111111',
        '11111111-1111-4111-c111-111111111111',
        'AAAAAAAA-1111-4111-8111-111111111111',
      ]) {
        expect(isDeviceId(value), isFalse, reason: value);
      }
    });
  });
}

/// Always returns [value], to check the bit masking at the edges.
class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final int value;

  @override
  int nextInt(int max) => value % max;

  @override
  bool nextBool() => value.isOdd;

  @override
  double nextDouble() => 0;
}
