import 'package:flutter_test/flutter_test.dart';
import 'package:nbe_appointment_booking_app/core/helper/validators.dart';

/// Century digit, birth date (yyMMdd), then seven more digits.
String id(String century, String birthDate) => '$century${birthDate}1234567';

void main() {
  final today = DateTime(2026, 12, 13);
  String? validate(String? value) =>
      Validators.validateNationalId(value, today: today);

  test('accepts a well-formed ID', () {
    expect(validate('29501011234567'), isNull);
    expect(validate('  29501011234567  '), isNull);
  });

  test('accepts Arabic-Indic and Persian digits', () {
    expect(validate('٢٩٥٠١٠١١٢٣٤٥٦٧'), isNull);
    expect(validate('۲۹۵۰۱۰۱۱۲۳۴۵۶۷'), isNull);
    expect(Validators.toWesternDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
  });

  test('asks for the ID when it is missing', () {
    for (final value in [null, '', '   ']) {
      expect(validate(value), Validators.nationalIdRequired);
    }
  });

  test('rejects anything that is not exactly 14 digits', () {
    for (final value in [
      '2980512',
      '2950101123456',
      '295010112345678',
      '2950101123456a',
      '2950101 123456',
      '2950101-123456',
    ]) {
      expect(validate(value), Validators.nationalIdWrongLength, reason: value);
    }
  });

  test('rejects a century digit other than 2 or 3', () {
    for (final century in ['0', '1', '4', '9']) {
      expect(validate(id(century, '950101')), Validators.nationalIdInvalid);
    }
  });

  test('rejects birth dates that do not exist', () {
    for (final birthDate in [
      '950001', // month 0
      '951301', // month 13
      '950100', // day 0
      '950132', // day 32
      '950431', // 31 April
      '950229', // 1995 is not a leap year
    ]) {
      expect(
        validate(id('2', birthDate)),
        Validators.nationalIdInvalid,
        reason: birthDate,
      );
    }
  });

  test('handles leap years in both centuries', () {
    expect(validate(id('2', '960229')), isNull); // 1996
    expect(validate(id('3', '000229')), isNull); // 2000
    expect(validate(id('2', '000229')), Validators.nationalIdInvalid); // 1900
  });

  test('rejects a birth date in the future', () {
    expect(validate(id('3', '261213')), isNull); // born today
    expect(validate(id('3', '261214')), Validators.nationalIdInvalid);
  });

  test('applies every rule to Arabic-Indic and mixed digits', () {
    expect(validate('2950101١٢٣٤٥٦٧'), isNull);
    expect(validate('١٩٥٠١٠١١٢٣٤٥٦٧'), Validators.nationalIdInvalid);
    expect(validate('٢٩٥٠٤٣١١٢٣٤٥٦٧'), Validators.nationalIdInvalid);
    expect(validate('٢٩٨٠٥١٢'), Validators.nationalIdWrongLength);
  });

  test('works without a given date', () {
    expect(Validators.validateNationalId('29501011234567'), isNull);
    expect(
      Validators.validateNationalId(id('3', '991231')), // the year 2099
      Validators.nationalIdInvalid,
    );
  });
}
