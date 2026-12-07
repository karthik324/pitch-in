import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/core/phone/phone_number.dart';

void main() {
  group('normalize (mirrors public.normalize_phone)', () {
    const cases = {
      '9876543210': '+919876543210',
      '98765 43210': '+919876543210',
      '98765-43210': '+919876543210',
      '098765 43210': '+919876543210',
      '919876543210': '+919876543210',
      '+91 98765 43210': '+919876543210',
      ' +91-98765-43210 ': '+919876543210',
      '+44 7700 900123': '+447700900123',
      '12345': '+12345',
    };
    cases.forEach((input, expected) {
      test('"$input" → $expected', () {
        expect(PhoneNumber.normalize(input), expected);
      });
    });

    test('blank is null', () {
      expect(PhoneNumber.normalize(null), isNull);
      expect(PhoneNumber.normalize('   '), isNull);
    });
  });

  group('parse', () {
    test('accepts Indian mobiles and foreign E.164 numbers', () {
      expect(PhoneNumber.parse('98765 43210'), '+919876543210');
      expect(PhoneNumber.parse('6000000000'), '+916000000000');
      expect(PhoneNumber.parse('+44 7700 900123'), '+447700900123');
    });

    test('rejects bad numbers', () {
      for (final bad in [
        '',
        '12345',
        '5876543210', // Indian mobiles start with 6–9
        '+91 98765 4321', // 9 digits
        '+91 98765 432100', // 11 digits
        '+0123456789',
        '+1234567890123456', // longer than E.164
      ]) {
        expect(PhoneNumber.parse(bad), isNull, reason: bad);
      }
    });
  });
}
