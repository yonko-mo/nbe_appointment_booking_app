/// Why a booking, or loading its slots, failed.
enum BookingFailure {
  slotTaken('تم حجز هذا الموعد للتو، يرجى اختيار موعد آخر.'),
  noConnection('تعذر الاتصال، تأكد من الإنترنت وحاول مرة أخرى.'),

  /// The server refused a booking of a free slot without saying why, so the
  /// message must not claim a reason.
  refused('تعذر الحجز. قد يكون لهذا الرقم القومي حجز قادم بالفعل.'),
  unknown('حدث خطأ غير متوقع، يرجى المحاولة مرة أخرى.');

  const BookingFailure(this.message);

  /// Shown to the user.
  final String message;
}

class BookingException implements Exception {
  const BookingException(this.failure);

  final BookingFailure failure;

  String get message => failure.message;

  @override
  String toString() => 'BookingException(${failure.name})';
}
