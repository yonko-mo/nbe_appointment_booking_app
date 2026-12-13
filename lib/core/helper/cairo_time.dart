import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Calendar dates in Egypt, whatever the device's time zone is.
abstract final class CairoTime {
  static final tz.Location _cairo = () {
    tz_data.initializeTimeZones();
    return tz.getLocation('Africa/Cairo');
  }();

  /// The date in Cairo at [instant], as `DateTime(year, month, day)`.
  static DateTime dateOf(DateTime instant) {
    final cairo = tz.TZDateTime.from(instant, _cairo);
    return DateTime(cairo.year, cairo.month, cairo.day);
  }
}
