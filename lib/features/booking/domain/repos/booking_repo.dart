import '../models/booking_details.dart';

abstract class BookingRepo {
  /// The booked times of a branch on a date, updating as others book.
  ///
  /// Errors are `BookingException`s.
  Stream<Set<String>> watchTakenSlots({
    required String branchId,
    required DateTime date,
  });

  /// Saves the booking and returns what was booked. Throws a
  /// `BookingException` if it was not saved.
  ///
  /// What was booked can be an earlier attempt whose result was unknown until
  /// now, rather than [details].
  Future<BookingDetails> book(BookingDetails details);
}
