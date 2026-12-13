import 'cairo_time.dart';

abstract final class Validators {
  static const String nationalIdRequired =
      'يجب إدخال الرقم القومي المكون من 14 رقماً';
  static const String nationalIdWrongLength =
      'الرقم القومي غير صحيح، يجب إدخال 14 رقماً';
  static const String nationalIdInvalid = 'الرقم القومي غير صحيح';

  /// Converts Arabic-Indic (٠-٩) and Persian (۰-۹) digits to 0-9.
  static String toWesternDigits(String input) {
    return String.fromCharCodes(
      input.runes.map((rune) {
        if (rune >= 0x0660 && rune <= 0x0669) return rune - 0x0660 + 0x30;
        if (rune >= 0x06F0 && rune <= 0x06F9) return rune - 0x06F0 + 0x30;
        return rune;
      }),
    );
  }

  /// Returns an Arabic error message, or null when the format is valid.
  ///
  /// Checks 14 digits, a century digit of 2 or 3 and a real birth date that is
  /// not after [today] (by default, today in Cairo). This is a format check
  /// only: it cannot prove that the ID exists or belongs to the person.
  static String? validateNationalId(String? value, {DateTime? today}) {
    final id = toWesternDigits(value?.trim() ?? '');
    if (id.isEmpty) return nationalIdRequired;
    if (!RegExp(r'^[0-9]{14}$').hasMatch(id)) return nationalIdWrongLength;

    final century = switch (id[0]) {
      '2' => 1900,
      '3' => 2000,
      _ => null,
    };
    if (century == null) return nationalIdInvalid;

    final year = century + int.parse(id.substring(1, 3));
    final month = int.parse(id.substring(3, 5));
    final day = int.parse(id.substring(5, 7));
    // DateTime turns 31 April into 1 May, so compare the parts back.
    final birthDate = DateTime(year, month, day);
    if (birthDate.month != month ||
        birthDate.day != day ||
        birthDate.isAfter(today ?? CairoTime.dateOf(DateTime.now()))) {
      return nationalIdInvalid;
    }
    return null;
  }
}
