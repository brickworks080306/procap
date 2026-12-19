import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/auth/phone_number.dart';

void main() {
  group('accepts Indian mobile numbers however they are typed', () {
    const expected = '+919876543210';
    for (final typed in [
      '9876543210',
      '98765 43210',
      '98765-43210',
      '09876543210',
      '919876543210',
      '+91 98765 43210',
    ]) {
      test('"$typed"', () => expect(toIndianMobileE164(typed), expected));
    }
  });

  test('accepts every valid first digit, 6 to 9', () {
    for (final first in ['6', '7', '8', '9']) {
      expect(toIndianMobileE164('${first}123456789'), '+91${first}123456789');
    }
  });

  group('rejects what is not an Indian mobile number', () {
    for (final typed in [
      '',
      '12345',
      '5876543210',
      '987654321',
      '98765432100',
      '0098765432',
      '449876543210',
      'abcdefghij',
    ]) {
      test('"$typed"', () => expect(toIndianMobileE164(typed), isNull));
    }
  });

  group('the phone field keeps the national 10 digits', () {
    String typedInto(String text) =>
        const IndianMobileInputFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text)).text;

    for (final (pasted, kept) in [
      ('+91 98765 43210', '9876543210'),
      ('919876543210', '9876543210'),
      ('09876543210', '9876543210'),
      ('98765-43210', '9876543210'),
      ('98765', '98765'),
      ('9876543210999', '9876543210'),
    ]) {
      test('"$pasted" becomes "$kept"', () => expect(typedInto(pasted), kept));
    }
  });
}
