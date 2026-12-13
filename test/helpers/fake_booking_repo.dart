import 'dart:async';

import 'package:nbe_appointment_booking_app/core/errors/booking_exception.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/models/booking_details.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/repos/booking_repo.dart';

/// A booking backend the test drives by hand. No Firebase.
class FakeBookingRepo implements BookingRepo {
  /// Every `watchTakenSlots` call, as (branch ID, date).
  final List<(String, DateTime)> watched = [];

  /// Every `book` call.
  final List<BookingDetails> booked = [];

  StreamController<Set<String>>? _slots;
  Completer<BookingDetails>? _booking;

  /// Whether the latest slot stream still has a listener.
  bool get isWatched => _slots?.hasListener ?? false;

  @override
  Stream<Set<String>> watchTakenSlots({
    required String branchId,
    required DateTime date,
  }) {
    watched.add((branchId, date));
    final controller = StreamController<Set<String>>();
    _slots = controller;
    return controller.stream;
  }

  @override
  Future<BookingDetails> book(BookingDetails details) {
    booked.add(details);
    final completer = Completer<BookingDetails>();
    _booking = completer;
    return completer.future;
  }

  void sendSlots(Set<String> taken) => _slots!.add(taken);

  void failSlots(BookingFailure failure) =>
      _slots!.addError(BookingException(failure));

  /// Saves the latest booking, or reports [earlier] as the one saved.
  void succeed([BookingDetails? earlier]) =>
      _booking!.complete(earlier ?? booked.last);

  void fail(Object error) => _booking!.completeError(error);
}
