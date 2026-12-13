import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

/// Arabic, right-to-left, with Western digits (0-9).
abstract final class AppLocale {
  static const Locale arabic = Locale('ar');

  /// Call before `runApp`: intl writes Arabic dates with Arabic-Indic digits
  /// unless told otherwise.
  static void useWesternDigits() {
    DateFormat.useNativeDigitsByDefaultFor(arabic.languageCode, false);
  }
}
