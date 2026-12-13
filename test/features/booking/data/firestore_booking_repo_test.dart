import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nbe_appointment_booking_app/core/errors/booking_exception.dart';
import 'package:nbe_appointment_booking_app/core/services/firestore_service.dart';
import 'package:nbe_appointment_booking_app/features/booking/data/repos/firestore_booking_repo.dart';
import 'package:nbe_appointment_booking_app/features/booking/data/static_branches.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/models/booking_details.dart';

/// Firestore as the repository sees it, driven by each test.
class _FakeFirestoreService implements FirestoreService {
  /// One per transaction started, so a test can finish it when it likes.
  final List<Completer<Map<String, dynamic>?>> transactions = [];
  final List<Map<String, Map<String, dynamic>>> written = [];
  String? guard;

  /// What a later read of the slot finds. Null: no document.
  Map<String, dynamic>? slotOnServer;

  /// Thrown by such a read, when set.
  Object? readFailure;

  /// Such a read never answers.
  bool readHangs = false;

  final List<String> reads = [];
  Map<String, Object>? query;
  Stream<List<Map<String, dynamic>>> slots = const Stream.empty();

  @override
  Future<Map<String, dynamic>?> setAllUnlessExists({
    required String guardPath,
    required Map<String, Map<String, dynamic>> documents,
  }) {
    guard = guardPath;
    written.add(documents);
    final transaction = Completer<Map<String, dynamic>?>();
    transactions.add(transaction);
    return transaction.future;
  }

  @override
  Future<Map<String, dynamic>?> read(String path) {
    reads.add(path);
    if (readHangs) return Completer<Map<String, dynamic>?>().future;
    if (readFailure != null) return Future.error(readFailure!);
    return Future.value(slotOnServer);
  }

  @override
  Stream<List<Map<String, dynamic>>> watch(
    String collection, {
    required Map<String, Object> equalTo,
  }) {
    query = equalTo;
    return slots;
  }

  /// The slot this service's latest transaction would have written.
  Map<String, dynamic> get lastSlot => written.last['slots/$_slotId']!;
  String get lastRef => lastSlot['ref'] as String;
}

const _slotId = 'cairo_el_sabeen_2027-01-04_0915';
const _otherRef = 'ffffffffffffffffffffffffffffffff';

final _details = BookingDetails(
  nationalId: '29501011234567',
  branch: staticBranches.first,
  date: DateTime(2027, 1, 4),
  time: '09:15',
);

final _laterDetails = BookingDetails(
  nationalId: '29501011234567',
  branch: staticBranches.first,
  date: DateTime(2027, 1, 4),
  time: '09:30',
);

Matcher _throwsFailure(BookingFailure failure) => throwsA(
  isA<BookingException>().having((e) => e.failure, 'failure', failure),
);

FirebaseException _firebase(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  late _FakeFirestoreService service;
  late FirestoreBookingRepo repo;

  setUp(() {
    service = _FakeFirestoreService();
    // Short limits keep the tests fast; the app uses 14 s and 20 s.
    repo = FirestoreBookingRepo(
      service,
      commitTimeout: const Duration(milliseconds: 100),
      bookingTimeout: const Duration(milliseconds: 300),
    );
  });

  /// Starts a booking and lets the transaction end with [result].
  Future<BookingDetails> book(
    BookingDetails details, {
    Map<String, dynamic>? found,
    Object? error,
  }) {
    final booking = repo.book(details);
    final transaction = service.transactions.last;
    error == null
        ? transaction.complete(found)
        : transaction.completeError(error);
    return booking;
  }

  group('a reference', () {
    test('is 32 random hexadecimal characters', () {
      final refs = {
        for (var i = 0; i < 1000; i++) FirestoreBookingRepo.randomReference(),
      };
      expect(refs, hasLength(1000));
      for (final ref in refs) {
        expect(ref, matches(RegExp(r'^[0-9a-f]{32}$')));
      }
    });

    test('is new for every attempt', () async {
      await book(_details);
      final first = service.lastRef;
      await book(_details);
      expect(service.lastRef, isNot(first));
    });
  });

  test('writes three linked documents, the slot with a reference', () async {
    expect(await book(_details), same(_details));

    expect(service.guard, 'slots/$_slotId');
    final documents = service.written.single;
    expect(documents.keys, [
      'slots/$_slotId',
      'bookings/$_slotId',
      'nationalIds/29501011234567',
    ]);
    expect(documents['slots/$_slotId'], {
      'branchId': 'cairo_el_sabeen',
      'date': '2027-01-04',
      'time': '09:15',
      'ref': service.lastRef,
    });
    final booking = documents['bookings/$_slotId']!;
    expect(booking.remove('createdAt'), isA<FieldValue>());
    expect(booking, {
      'nationalId': '29501011234567',
      'branchId': 'cairo_el_sabeen',
      'branchName': staticBranches.first.name,
      'date': '2027-01-04',
      'time': '09:15',
    });
    // Nothing personal in the public slot.
    expect(
      documents['slots/$_slotId']!.values,
      isNot(contains(_details.nationalId)),
    );
    expect(documents['nationalIds/29501011234567'], {
      'slotId': _slotId,
      'date': '2027-01-04',
    });
    expect(service.reads, isEmpty);
  });

  group('when the transaction finds the slot taken', () {
    test('by someone else, says so', () async {
      final booking = repo.book(_details);
      service.transactions.last.complete({'ref': _otherRef});
      await expectLater(booking, _throwsFailure(BookingFailure.slotTaken));
    });

    test('by this same attempt, whose answer was lost, succeeds', () async {
      final booking = repo.book(_details);
      service.transactions.last.complete({'ref': service.lastRef});
      expect(await booking, same(_details));
    });
  });

  group('after a lost answer, reading the slot back', () {
    for (final code in ['unavailable', 'unknown', 'deadline-exceeded']) {
      test('finds our reference ($code): success', () async {
        final booking = repo.book(_details);
        service.slotOnServer = {'ref': service.lastRef};
        service.transactions.last.completeError(_firebase(code));
        expect(await booking, same(_details));
        expect(service.reads, ['slots/$_slotId']);
      });
    }

    test('finds another reference: the slot was taken', () async {
      service.slotOnServer = {'ref': _otherRef};
      await expectLater(
        book(_details, error: _firebase('unavailable')),
        _throwsFailure(BookingFailure.slotTaken),
      );
    });

    test('finds no slot: not saved, connection message', () async {
      await expectLater(
        book(_details, error: _firebase('unavailable')),
        _throwsFailure(BookingFailure.noConnection),
      );
    });

    test('fails too: connection message, nothing claimed', () async {
      service.readFailure = _firebase('unavailable');
      await expectLater(
        book(_details, error: _firebase('unavailable')),
        _throwsFailure(BookingFailure.noConnection),
      );
    });
  });

  group('after a refusal', () {
    test('a slot with our reference is our booking', () async {
      final booking = repo.book(_details);
      service.slotOnServer = {'ref': service.lastRef};
      service.transactions.last.completeError(_firebase('permission-denied'));
      expect(await booking, same(_details));
    });

    test('a slot with another reference was taken', () async {
      service.slotOnServer = {'ref': _otherRef};
      await expectLater(
        book(_details, error: _firebase('permission-denied')),
        _throwsFailure(BookingFailure.slotTaken),
      );
    });

    test('a free slot gets the message that claims nothing', () async {
      await expectLater(
        book(_details, error: _firebase('permission-denied')),
        _throwsFailure(BookingFailure.refused),
      );
    });

    test('a failed check gets the connection message', () async {
      service.readFailure = _firebase('unavailable');
      await expectLater(
        book(_details, error: _firebase('permission-denied')),
        _throwsFailure(BookingFailure.noConnection),
      );
    });
  });

  test('an unknown error with the server answering stays unknown', () async {
    await expectLater(
      book(_details, error: _firebase('unknown')),
      _throwsFailure(BookingFailure.unknown),
    );
    await expectLater(
      book(_details, error: _firebase('resource-exhausted')),
      _throwsFailure(BookingFailure.unknown),
    );
  });

  group('the time limit', () {
    test('a save that never answers, then a free slot: connection message, '
        'in time', () async {
      final clock = Stopwatch()..start();
      await expectLater(
        repo.book(_details),
        _throwsFailure(BookingFailure.noConnection),
      );
      expect(clock.elapsed, lessThan(const Duration(milliseconds: 300)));
      expect(service.reads, ['slots/$_slotId']);
    });

    test('a save that never answers but took the slot: success', () async {
      final booking = repo.book(_details);
      service.slotOnServer = {'ref': service.lastRef};
      expect(await booking, same(_details));
    });

    test('a check that never answers still ends in time', () async {
      service.readHangs = true;
      final clock = Stopwatch()..start();
      await expectLater(
        repo.book(_details),
        _throwsFailure(BookingFailure.noConnection),
      );
      expect(clock.elapsed, lessThan(const Duration(milliseconds: 450)));
    });

    test('the app limits are 14 s for the save and 20 s overall', () {
      final real = FirestoreBookingRepo(service);
      expect(real.commitTimeout, const Duration(seconds: 14));
      expect(real.bookingTimeout, const Duration(seconds: 20));
    });
  });

  group('trying again after an unknown result', () {
    test('while the first may still arrive, nothing new starts', () async {
      await expectLater(
        repo.book(_details),
        _throwsFailure(BookingFailure.noConnection),
      );
      await expectLater(
        repo.book(_laterDetails),
        _throwsFailure(BookingFailure.noConnection),
      );
      expect(service.transactions, hasLength(1));
    });

    test('shows the first booking once it turns out saved', () async {
      await expectLater(
        repo.book(_details),
        _throwsFailure(BookingFailure.noConnection),
      );
      service.slotOnServer = {'ref': service.lastRef};

      // Even if the user has meanwhile chosen another time.
      expect(await repo.book(_laterDetails), same(_details));
      expect(service.transactions, hasLength(1));

      // Resolved: the next attempt is a normal one.
      service.slotOnServer = null;
      expect(await book(_laterDetails), same(_laterDetails));
      expect(service.transactions, hasLength(2));
    });

    test('starts again once the first has ended unsaved', () async {
      await expectLater(
        repo.book(_details),
        _throwsFailure(BookingFailure.noConnection),
      );
      service.transactions.single.completeError(_firebase('unavailable'));
      await pumpEventQueue();

      final retry = repo.book(_details);
      await pumpEventQueue(); // the earlier attempt is checked first
      expect(service.transactions, hasLength(2));
      service.transactions.last.complete(null);
      expect(await retry, same(_details));
    });

    test('starts again once someone else took that slot', () async {
      await expectLater(
        repo.book(_details),
        _throwsFailure(BookingFailure.noConnection),
      );
      service.slotOnServer = {'ref': _otherRef};
      final retry = repo.book(_laterDetails);
      await pumpEventQueue();
      service.slotOnServer = null;
      service.transactions.last.complete(null);
      expect(await retry, same(_laterDetails));
    });
  });

  test('reads the taken times of one branch and date', () async {
    service.slots = Stream.value([
      {'time': '09:00', 'ref': _otherRef},
      {'time': '14:45', 'ref': _otherRef},
    ]);
    final taken = await repo
        .watchTakenSlots(branchId: 'giza_dokki', date: DateTime(2027, 1, 4))
        .first;

    expect(service.query, {'branchId': 'giza_dokki', 'date': '2027-01-04'});
    expect(taken, {'09:00', '14:45'});
  });

  test('turns loading errors into booking errors', () async {
    service.slots = Stream.error(_firebase('permission-denied'));
    await expectLater(
      repo.watchTakenSlots(branchId: 'giza_dokki', date: DateTime(2027, 1, 4)),
      emitsError(
        isA<BookingException>().having(
          (e) => e.failure,
          'failure',
          BookingFailure.unknown,
        ),
      ),
    );
  });
}
