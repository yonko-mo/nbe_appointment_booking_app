import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/booking_exception.dart';
import '../../../../core/services/firestore_service.dart';
import '../../domain/models/booking_details.dart';
import '../../domain/repos/booking_repo.dart';

/// Bookings in Firestore. `firestore.rules` enforces the booking rules.
///
/// A booking is three documents written together:
/// `slots/{slotId}`, `bookings/{slotId}` and `nationalIds/{nationalId}`.
/// The last two can never be read by the app.
///
/// Each attempt also stores a random reference in its slot. When the result of
/// an attempt is unknown (a lost answer, a timeout), reading the slot back
/// shows whether this attempt is the one that took it. The reference holds
/// nothing personal and is never shown.
class FirestoreBookingRepo implements BookingRepo {
  FirestoreBookingRepo(
    this._firestore, {
    String Function()? newReference,
    this.bookingTimeout = const Duration(seconds: 20),
    this.commitTimeout = const Duration(seconds: 14),
  }) : _newReference = newReference ?? randomReference;

  final FirestoreService _firestore;
  final String Function() _newReference;

  /// The longest the user waits for one booking, checks included.
  final Duration bookingTimeout;

  /// The longest the save itself may take, leaving time to check the result.
  final Duration commitTimeout;

  /// An earlier attempt whose result is still unknown.
  _Attempt? _unresolved;

  /// 32 hexadecimal characters from a secure random source.
  static String randomReference() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  /// `yyyy-MM-dd`, always with Western digits.
  static String dateKey(DateTime date) =>
      '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}';

  /// One ID per branch, date and time, so a slot can be taken only once.
  static String slotId(String branchId, DateTime date, String time) =>
      '${branchId}_${dateKey(date)}_${time.replaceAll(':', '')}';

  @override
  Stream<Set<String>> watchTakenSlots({
    required String branchId,
    required DateTime date,
  }) {
    return _firestore
        .watch('slots', equalTo: {'branchId': branchId, 'date': dateKey(date)})
        .map((slots) => {for (final slot in slots) slot['time'] as String})
        .handleError((Object error) => throw _toBookingException(error));
  }

  @override
  Future<BookingDetails> book(BookingDetails details) async {
    final clock = Stopwatch()..start();
    Duration timeLeft() {
      final left = bookingTimeout - clock.elapsed;
      return left.isNegative ? Duration.zero : left;
    }

    // Never start again while an earlier attempt may still be saved.
    final earlier = _unresolved;
    if (earlier != null) {
      if (await _isSaved(earlier, timeLeft())) return earlier.details;
      if (_unresolved != null) {
        throw const BookingException(BookingFailure.noConnection);
      }
    }

    final attempt = _start(details);
    final Object error;
    try {
      final existing = await attempt.result.timeout(
        commitTimeout < timeLeft() ? commitTimeout : timeLeft(),
      );
      _unresolved = null;
      // Found taken inside the transaction: perhaps by an earlier try of this
      // same transaction whose answer was lost.
      if (existing == null || existing['ref'] == attempt.ref) return details;
      throw const BookingException(BookingFailure.slotTaken);
    } on BookingException {
      rethrow;
    } catch (e) {
      error = e;
    }

    // The result is unknown: the slot shows whether this attempt took it.
    final Map<String, dynamic>? slot;
    try {
      slot = await _firestore.read(attempt.slotPath).timeout(timeLeft());
    } catch (_) {
      throw const BookingException(BookingFailure.noConnection);
    }
    if (slot != null) {
      _unresolved = null;
      if (slot['ref'] == attempt.ref) return details;
      throw const BookingException(BookingFailure.slotTaken);
    }
    // Not saved yet. Unless the attempt has ended, it may still arrive.
    if (attempt.isDone) _unresolved = null;
    throw BookingException(_reasonNotSaved(error));
  }

  _Attempt _start(BookingDetails details) {
    final date = dateKey(details.date);
    final id = slotId(details.branch.id, details.date, details.time);
    final ref = _newReference();
    final attempt = _Attempt(
      details: details,
      slotPath: 'slots/$id',
      ref: ref,
      result: _firestore.setAllUnlessExists(
        guardPath: 'slots/$id',
        documents: {
          'slots/$id': {
            'branchId': details.branch.id,
            'date': date,
            'time': details.time,
            'ref': ref,
          },
          'bookings/$id': {
            'nationalId': details.nationalId,
            'branchId': details.branch.id,
            'branchName': details.branch.name,
            'date': date,
            'time': details.time,
            'createdAt': FieldValue.serverTimestamp(),
          },
          'nationalIds/${details.nationalId}': {'slotId': id, 'date': date},
        },
      ),
    );
    _unresolved = attempt;
    return attempt;
  }

  /// Whether [attempt] took its slot. Forgets it once that is known.
  Future<bool> _isSaved(_Attempt attempt, Duration timeLeft) async {
    final Map<String, dynamic>? slot;
    try {
      slot = await _firestore.read(attempt.slotPath).timeout(timeLeft);
    } catch (_) {
      return false;
    }
    if (slot != null || attempt.isDone) _unresolved = null;
    return slot != null && slot['ref'] == attempt.ref;
  }

  /// Why an attempt failed, once its slot is known to be free.
  static BookingFailure _reasonNotSaved(Object error) {
    // The rules do not say why they refuse, so the message claims nothing.
    if (error is FirebaseException && error.code == 'permission-denied') {
      return BookingFailure.refused;
    }
    return _isOffline(error)
        ? BookingFailure.noConnection
        : BookingFailure.unknown;
  }

  static bool _isOffline(Object error) =>
      error is TimeoutException ||
      error is FirebaseException &&
          const {
            'unavailable',
            'deadline-exceeded',
            'network-request-failed',
          }.contains(error.code);

  static BookingException _toBookingException(Object error) => BookingException(
    _isOffline(error) ? BookingFailure.noConnection : BookingFailure.unknown,
  );

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

/// One try at writing a booking.
class _Attempt {
  _Attempt({
    required this.details,
    required this.slotPath,
    required this.ref,
    required this.result,
  }) {
    result.then((_) => isDone = true, onError: (Object _) => isDone = true);
  }

  final BookingDetails details;
  final String slotPath;
  final String ref;

  /// What the transaction returns: null once written, or the slot found.
  final Future<Map<String, dynamic>?> result;

  /// The transaction has ended, so it can no longer save anything.
  bool isDone = false;
}
