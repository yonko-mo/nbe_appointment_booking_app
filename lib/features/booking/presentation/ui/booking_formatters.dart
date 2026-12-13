import 'package:intl/intl.dart';

/// Display formats taken from the design.
abstract final class BookingFormatters {
  /// "الأحد، 13 ديسمبر 2026"
  static String date(DateTime date) =>
      DateFormat('EEEE، d MMMM y', 'ar').format(date);

  /// Egyptian wording for a slot: "09:00" is "9 صباحًا", "12:00" is
  /// "12 ظهرًا" and "13:15" is "1:15 ظهرًا". Display only: slots stay in
  /// 24-hour form everywhere else.
  static String time(String slot) {
    final [hour, minute] = slot.split(':');
    final value = int.parse(hour);
    final twelveHour = value % 12 == 0 ? 12 : value % 12;
    final clock = minute == '00' ? '$twelveHour' : '$twelveHour:$minute';
    // Every slot from noon to closing is "ظهرًا".
    final period = value < 12 ? 'صباحًا' : 'ظهرًا';
    return '$clock $period';
  }

  /// Keeps the first 7 and last 2 digits: "2950101•••••67".
  static String maskedNationalId(String id) =>
      '${id.substring(0, 7)}•••••${id.substring(12)}';
}
