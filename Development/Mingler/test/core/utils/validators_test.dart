import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/utils/validators.dart';

void main() {
  group('normalisePhone', () {
    test('accepts the common Pakistani formats', () {
      for (final raw in ['0300 1234567', '300-1234567', '+92 300 1234567', '923001234567', '3001234567']) {
        expect(GmValidators.normalisePhone(raw), '+923001234567', reason: raw);
      }
    });

    test('refuses other numbers', () {
      for (final raw in ['', '12345', '0400 1234567', '+44 7700 900123', '0300 12345678']) {
        expect(GmValidators.normalisePhone(raw), isNull, reason: raw);
      }
    });
  });

  test('email, name and code rules match the API', () {
    expect(GmValidators.isEmail('sara@example.com'), isTrue);
    expect(GmValidators.isEmail('sara@example'), isFalse);
    expect(GmValidators.isName('Sara Ahmed'), isTrue);
    expect(GmValidators.isName("O'Neil-Khan"), isTrue);
    expect(GmValidators.isName('S'), isFalse);
    expect(GmValidators.isName('Sara 2'), isFalse);
    expect(GmValidators.isCode('123456'), isTrue);
    expect(GmValidators.isCode('12345'), isFalse);
    expect(GmValidators.isCode('12a456'), isFalse);
  });

  test('isAdult needs 18 full years', () {
    final today = DateTime(2027, 1, 30);
    expect(GmValidators.isAdult(DateTime(2009, 1, 30), today), isTrue);
    expect(GmValidators.isAdult(DateTime(2009, 1, 31), today), isFalse);
    expect(GmValidators.isAdult(DateTime(1890, 1, 1), today), isFalse);
  });
}
