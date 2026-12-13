import '../../../core/helper/cairo_time.dart';

/// Working days, time slots and the booking window.
///
/// Dates are calendar dates: only year, month and day matter.
class BookingSchedule {
  BookingSchedule({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// How many working days ahead can be booked, not counting today.
  /// Ten is two working weeks. This is the only place the app defines it.
  static const int bookingWindowWorkingDays = 10;

  static const int openingHour = 9;
  static const int closingHour = 15;
  static const int slotMinutes = 15;

  final DateTime Function() _clock;

  /// "09:00", "09:15" ... "14:45": 24 slots. The last one ends at 15:00.
  static final List<String> slots = List.unmodifiable([
    for (
      var minutes = openingHour * 60;
      minutes < closingHour * 60;
      minutes += slotMinutes
    )
      '${_twoDigits(minutes ~/ 60)}:${_twoDigits(minutes % 60)}',
  ]);

  /// Today's date in Cairo.
  DateTime get today => CairoTime.dateOf(_clock());

  /// Sunday to Thursday.
  static bool isWorkingDay(DateTime date) =>
      date.weekday != DateTime.friday && date.weekday != DateTime.saturday;

  /// The working days that can be booked now, earliest first. Today is never
  /// included, and Fridays and Saturdays do not count.
  List<DateTime> get bookableDates {
    final dates = <DateTime>[];
    var date = today;
    while (dates.length < bookingWindowWorkingDays) {
      // Calendar arithmetic, so daylight saving never shifts the date.
      date = DateTime(date.year, date.month, date.day + 1);
      if (isWorkingDay(date)) dates.add(date);
    }
    return List.unmodifiable(dates);
  }

  DateTime get firstBookableDate => bookableDates.first;

  DateTime get lastBookableDate => bookableDates.last;

  bool isBookable(DateTime date) =>
      bookableDates.contains(DateTime(date.year, date.month, date.day));

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
