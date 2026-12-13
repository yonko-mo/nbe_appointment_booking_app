import 'package:flutter_test/flutter_test.dart';

import 'package:nbe_appointment_booking_app/features/booking/domain/booking_schedule.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/booking_formatters.dart';

void main() {
  test('writes slots in Egyptian wording', () {
    expect(BookingFormatters.time('09:00'), '9 صباحًا');
    expect(BookingFormatters.time('10:30'), '10:30 صباحًا');
    expect(BookingFormatters.time('11:00'), '11 صباحًا');
    expect(BookingFormatters.time('11:45'), '11:45 صباحًا');
    expect(BookingFormatters.time('12:00'), '12 ظهرًا');
    expect(BookingFormatters.time('12:15'), '12:15 ظهرًا');
    expect(BookingFormatters.time('13:00'), '1 ظهرًا');
    expect(BookingFormatters.time('14:45'), '2:45 ظهرًا');
  });

  test('every slot from noon is "ظهرًا" and none is "مساءً"', () {
    for (final slot in BookingSchedule.slots) {
      final noonOrLater = int.parse(slot.substring(0, 2)) >= 12;
      expect(
        BookingFormatters.time(slot),
        endsWith(noonOrLater ? 'ظهرًا' : 'صباحًا'),
        reason: slot,
      );
    }
  });

  test('hides the middle of a National ID', () {
    expect(
      BookingFormatters.maskedNationalId('29501011234567'),
      '2950101•••••67',
    );
  });
}
