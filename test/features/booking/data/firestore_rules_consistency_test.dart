// The security rules repeat some of what the app knows. These tests fail when
// the two drift apart. How the rules behave is tested in firestore_tests/.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:nbe_appointment_booking_app/features/booking/data/repos/firestore_booking_repo.dart';
import 'package:nbe_appointment_booking_app/features/booking/data/static_branches.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/booking_schedule.dart';

void main() {
  final rules = File('firestore.rules').readAsStringSync();

  test('the rules list the same 14 branches and names', () {
    final block = RegExp(
      r'function branches\(\) \{\s*return \{(.*?)\};',
      dotAll: true,
    ).firstMatch(rules)!.group(1)!;
    final inRules = {
      for (final match in RegExp(r"'([^']+)': '([^']+)'").allMatches(block))
        match.group(1)!: match.group(2)!,
    };

    expect(inRules, hasLength(14));
    expect(inRules, {
      for (final branch in staticBranches) branch.id: branch.name,
    });
  });

  test('the rules accept exactly the 24 slot times', () {
    final pattern = RegExp(r"time\.matches\('(.*?)'\)")
        .firstMatch(rules)!
        .group(1)!;
    final accepted = [
      for (var minutes = 0; minutes < 24 * 60; minutes++)
        '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
            '${'${minutes % 60}'.padLeft(2, '0')}',
    ].where(RegExp('^(?:$pattern)\$').hasMatch);

    expect(accepted, BookingSchedule.slots);
  });

  test('the rules accept the references the app makes', () {
    final pattern = RegExp(r"ref\.matches\('(.*?)'\)")
        .firstMatch(rules)!
        .group(1)!;
    final accepted = RegExp('^(?:$pattern)\$');
    for (var i = 0; i < 1000; i++) {
      expect(FirestoreBookingRepo.randomReference(), matches(accepted));
    }
  });

  // The rules accept a working day after today and at most 14 days ahead. That
  // is the app's window only while the two stay equal, every day of the year.
  test('14 days ahead is the same as 10 working days ahead', () {
    expect(rules, contains("duration.value(14, 'd')"));
    for (var day = 1; day <= 800; day++) {
      final today = DateTime(2026, 1, day);
      final schedule = BookingSchedule(
        clock: () => DateTime.utc(today.year, today.month, today.day, 10),
      );
      final byDays = [
        for (var ahead = 1; ahead <= 14; ahead++)
          DateTime(today.year, today.month, today.day + ahead),
      ].where(BookingSchedule.isWorkingDay);

      expect(schedule.bookableDates, byDays, reason: '$today');
    }
  });
}
