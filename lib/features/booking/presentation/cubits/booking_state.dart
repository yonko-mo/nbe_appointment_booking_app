import '../../domain/models/booking_details.dart';

/// One attempt to book.
sealed class BookingState {
  const BookingState();
}

final class BookingInitial extends BookingState {
  const BookingInitial();
}

final class BookingSubmitting extends BookingState {
  const BookingSubmitting();
}

/// The booking is saved.
final class BookingSuccess extends BookingState {
  const BookingSuccess(this.details);

  final BookingDetails details;
}

final class BookingFailed extends BookingState {
  const BookingFailed(this.message);

  final String message;
}
