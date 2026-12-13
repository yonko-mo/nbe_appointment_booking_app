import 'branch.dart';

/// What the user entered, after validation.
class BookingDetails {
  const BookingDetails({
    required this.nationalId,
    required this.branch,
    required this.date,
    required this.time,
  });

  /// 14 Western digits.
  final String nationalId;
  final Branch branch;

  /// Calendar date only.
  final DateTime date;

  /// A value from `BookingSchedule.slots`, such as "10:00".
  final String time;
}
