import 'package:flutter_test/flutter_test.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/booking_schedule.dart';

/// A schedule whose clock is fixed at noon UTC, mid-afternoon in Cairo.
BookingSchedule scheduleOn(int year, int month, int day) =>
    BookingSchedule(clock: () => DateTime.utc(year, month, day, 12));

BookingSchedule scheduleAt(DateTime instant) =>
    BookingSchedule(clock: () => instant);

void main() {
  group('slots', () {
    int minutes(String slot) {
      final [hour, minute] = slot.split(':').map(int.parse).toList();
      return hour * 60 + minute;
    }

    test('there are exactly 24, from 09:00 to 14:45', () {
      expect(BookingSchedule.slots, hasLength(24));
      expect(BookingSchedule.slots.first, '09:00');
      expect(BookingSchedule.slots.last, '14:45');
      expect(BookingSchedule.slots, isNot(contains('15:00')));
    });

    test('they are 15 minutes apart', () {
      final values = BookingSchedule.slots.map(minutes).toList();
      for (var i = 1; i < values.length; i++) {
        expect(values[i] - values[i - 1], 15);
      }
    });

    test('the list cannot be changed', () {
      expect(() => BookingSchedule.slots.add('15:00'), throwsUnsupportedError);
    });
  });

  group('working days', () {
    test('Sunday to Thursday are working days', () {
      // 13 December 2026 is a Sunday.
      for (var day = 13; day <= 17; day++) {
        expect(BookingSchedule.isWorkingDay(DateTime(2026, 12, day)), isTrue);
      }
    });

    test('Friday and Saturday are not', () {
      expect(BookingSchedule.isWorkingDay(DateTime(2026, 12, 18)), isFalse);
      expect(BookingSchedule.isWorkingDay(DateTime(2026, 12, 19)), isFalse);
    });
  });

  group('first bookable date', () {
    test('midweek it is the next day', () {
      expect(
        scheduleOn(2026, 12, 14).firstBookableDate,
        DateTime(2026, 12, 15),
      );
      expect(
        scheduleOn(2026, 12, 16).firstBookableDate,
        DateTime(2026, 12, 17),
      );
    });

    test('Thursday, Friday and Saturday all lead to Sunday', () {
      for (final day in [17, 18, 19]) {
        expect(
          scheduleOn(2026, 12, day).firstBookableDate,
          DateTime(2026, 12, 20),
          reason: 'today is $day December',
        );
      }
    });

    test('it crosses into the new year', () {
      // 31 December 2026 is a Thursday.
      expect(scheduleOn(2026, 12, 31).firstBookableDate, DateTime(2027, 1, 3));
    });
  });

  group('isBookable', () {
    final schedule = scheduleOn(2026, 12, 14);

    test('today is never bookable, even first thing in the morning', () {
      final earlyMorning = scheduleAt(DateTime.utc(2026, 12, 13, 22, 1));
      expect(earlyMorning.today, DateTime(2026, 12, 14));
      expect(earlyMorning.isBookable(DateTime(2026, 12, 14)), isFalse);
    });

    test('past dates are not bookable', () {
      expect(schedule.isBookable(DateTime(2026, 12, 13)), isFalse);
      expect(schedule.isBookable(DateTime(2025, 12, 15)), isFalse);
    });

    test('working days inside the window are bookable', () {
      expect(schedule.isBookable(DateTime(2026, 12, 15)), isTrue);
      expect(schedule.isBookable(DateTime(2026, 12, 21)), isTrue);
    });

    test('future Fridays and Saturdays are not', () {
      expect(schedule.isBookable(DateTime(2026, 12, 18)), isFalse);
      expect(schedule.isBookable(DateTime(2026, 12, 19)), isFalse);
    });

    test('the time of day of the chosen date is ignored', () {
      expect(schedule.isBookable(DateTime(2026, 12, 14, 23, 59)), isFalse);
      expect(schedule.isBookable(DateTime(2026, 12, 15, 0, 0)), isTrue);
    });
  });

  group('booking window of 10 working days', () {
    List<DateTime> december(List<int> days) => [
      for (final day in days) DateTime(2026, 12, day),
    ];

    test('counts only working days after today', () {
      // Today is Sunday 13 December.
      final schedule = scheduleOn(2026, 12, 13);
      expect(
        schedule.bookableDates,
        december([14, 15, 16, 17, 20, 21, 22, 23, 24, 27]),
      );
      expect(schedule.lastBookableDate, DateTime(2026, 12, 27));
    });

    test('the tenth working day is in, the eleventh is out', () {
      final schedule = scheduleOn(2026, 12, 13);
      expect(schedule.isBookable(DateTime(2026, 12, 27)), isTrue);
      expect(schedule.isBookable(DateTime(2026, 12, 28)), isFalse);
    });

    test('from Thursday, Friday or Saturday it is two full weeks', () {
      for (final day in [17, 18, 19]) {
        expect(
          scheduleOn(2026, 12, day).bookableDates,
          december([20, 21, 22, 23, 24, 27, 28, 29, 30, 31]),
          reason: 'today is $day December',
        );
      }
    });

    test('always holds 10 future working days, every day of two years', () {
      for (var offset = 0; offset < 731; offset++) {
        final schedule = scheduleAt(DateTime.utc(2026, 1, 1 + offset, 12));
        final dates = schedule.bookableDates;

        expect(dates, hasLength(BookingSchedule.bookingWindowWorkingDays));
        expect(dates.every(BookingSchedule.isWorkingDay), isTrue);
        expect(dates.first.isAfter(schedule.today), isTrue);
        for (var i = 1; i < dates.length; i++) {
          expect(dates[i].isAfter(dates[i - 1]), isTrue);
        }
      }
    });

    test('runs across the new year', () {
      // Today is Thursday 31 December 2026.
      final schedule = scheduleOn(2026, 12, 31);
      expect(schedule.firstBookableDate, DateTime(2027, 1, 3));
      expect(schedule.lastBookableDate, DateTime(2027, 1, 14));

      // Today is Sunday 27 December: the window starts in the old year.
      expect(scheduleOn(2026, 12, 27).bookableDates, [
        ...december([28, 29, 30, 31]),
        for (final day in [3, 4, 5, 6, 7, 10]) DateTime(2027, 1, day),
      ]);
    });

    test('includes 29 February in a leap year', () {
      // Today is Monday 28 February 2028.
      final schedule = scheduleOn(2028, 2, 28);
      expect(schedule.firstBookableDate, DateTime(2028, 2, 29));
      expect(schedule.lastBookableDate, DateTime(2028, 3, 13));
    });

    test('skips from 28 February to 1 March otherwise', () {
      // Today is Sunday 28 February 2027.
      expect(scheduleOn(2027, 2, 28).firstBookableDate, DateTime(2027, 3, 1));
    });

    test('moves at Cairo midnight in winter', () {
      final before = scheduleAt(DateTime.utc(2026, 12, 13, 21, 59));
      final after = scheduleAt(DateTime.utc(2026, 12, 13, 22));

      expect(before.firstBookableDate, DateTime(2026, 12, 14));
      expect(before.lastBookableDate, DateTime(2026, 12, 27));
      expect(after.firstBookableDate, DateTime(2026, 12, 15));
      expect(after.lastBookableDate, DateTime(2026, 12, 28));
    });

    test('moves at Cairo midnight in summer', () {
      final before = scheduleAt(DateTime.utc(2026, 7, 14, 20, 59));
      final after = scheduleAt(DateTime.utc(2026, 7, 14, 21));

      expect(before.firstBookableDate, DateTime(2026, 7, 15));
      expect(before.lastBookableDate, DateTime(2026, 7, 28));
      expect(after.firstBookableDate, DateTime(2026, 7, 16));
      expect(after.lastBookableDate, DateTime(2026, 7, 29));
    });
  });

  group('today follows the Cairo clock', () {
    test('in winter Cairo is UTC+2', () {
      expect(
        scheduleAt(DateTime.utc(2026, 12, 13, 21, 59)).today,
        DateTime(2026, 12, 13),
      );
      expect(
        scheduleAt(DateTime.utc(2026, 12, 13, 22)).today,
        DateTime(2026, 12, 14),
      );
    });

    test('in summer Cairo is UTC+3', () {
      expect(
        scheduleAt(DateTime.utc(2026, 7, 14, 20, 59)).today,
        DateTime(2026, 7, 14),
      );
      expect(
        scheduleAt(DateTime.utc(2026, 7, 14, 21)).today,
        DateTime(2026, 7, 15),
      );
    });
  });
}
