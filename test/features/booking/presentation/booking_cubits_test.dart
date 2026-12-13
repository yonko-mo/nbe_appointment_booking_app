import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nbe_appointment_booking_app/core/errors/booking_exception.dart';
import 'package:nbe_appointment_booking_app/features/booking/data/static_branches.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/models/booking_details.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/cubits/booking_cubit.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/cubits/booking_state.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/cubits/slots_cubit.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/cubits/slots_state.dart';

import '../../../helpers/fake_booking_repo.dart';

final _details = BookingDetails(
  nationalId: '29501011234567',
  branch: staticBranches.first,
  date: DateTime(2026, 12, 14),
  time: '10:00',
);

final _date = DateTime(2026, 12, 14);

final _earlier = BookingDetails(
  nationalId: '29501011234567',
  branch: staticBranches.first,
  date: DateTime(2026, 12, 14),
  time: '09:00',
);

Matcher _failed(BookingFailure failure) =>
    isA<BookingFailed>().having((s) => s.message, 'message', failure.message);

Matcher _slotsFailed(BookingFailure failure) =>
    isA<SlotsFailure>().having((s) => s.message, 'message', failure.message);

Matcher _loaded(Set<String> taken) =>
    isA<SlotsLoaded>().having((s) => s.taken, 'taken', taken);

void main() {
  late FakeBookingRepo repo;
  setUp(() => repo = FakeBookingRepo());

  group('BookingCubit', () {
    blocTest<BookingCubit, BookingState>(
      'loads, then succeeds',
      build: () => BookingCubit(repo),
      act: (cubit) async {
        final done = cubit.submit(_details);
        repo.succeed();
        await done;
      },
      expect: () => [isA<BookingSubmitting>(), isA<BookingSuccess>()],
    );

    for (final failure in BookingFailure.values) {
      blocTest<BookingCubit, BookingState>(
        'loads, then reports ${failure.name}',
        build: () => BookingCubit(repo),
        act: (cubit) async {
          final done = cubit.submit(_details);
          repo.fail(BookingException(failure));
          await done;
        },
        expect: () => [isA<BookingSubmitting>(), _failed(failure)],
      );
    }

    blocTest<BookingCubit, BookingState>(
      'shows what was actually booked, which can be an earlier attempt',
      build: () => BookingCubit(repo),
      act: (cubit) async {
        final done = cubit.submit(_details);
        repo.succeed(_earlier);
        await done;
      },
      expect: () => [
        isA<BookingSubmitting>(),
        isA<BookingSuccess>().having((s) => s.details, 'details', _earlier),
      ],
    );

    blocTest<BookingCubit, BookingState>(
      'ends loading on an unexpected error too',
      build: () => BookingCubit(repo),
      act: (cubit) async {
        final done = cubit.submit(_details);
        repo.fail(StateError('boom'));
        await done;
      },
      expect: () => [isA<BookingSubmitting>(), _failed(BookingFailure.unknown)],
    );

    blocTest<BookingCubit, BookingState>(
      'sends one booking at a time, and reset does not interrupt it',
      build: () => BookingCubit(repo),
      act: (cubit) async {
        final done = cubit.submit(_details);
        await cubit.submit(_details);
        cubit.reset();
        repo.succeed();
        await done;
      },
      expect: () => [isA<BookingSubmitting>(), isA<BookingSuccess>()],
      verify: (_) => expect(repo.booked, hasLength(1)),
    );
  });

  group('SlotsCubit', () {
    blocTest<SlotsCubit, SlotsState>(
      'waits for both a branch and a date',
      build: () => SlotsCubit(repo),
      act: (cubit) => cubit
        ..watch('cairo_moqattam', null)
        ..watch(null, _date),
      expect: () => <SlotsState>[],
      verify: (_) => expect(repo.watched, isEmpty),
    );

    blocTest<SlotsCubit, SlotsState>(
      'follows the slots as they change',
      build: () => SlotsCubit(repo),
      act: (cubit) async {
        cubit.watch('cairo_moqattam', _date);
        repo.sendSlots({});
        await pumpEventQueue();
        repo.sendSlots({'09:00'});
        await pumpEventQueue();
        // The same choice again keeps the same listener.
        cubit.watch('cairo_moqattam', _date);
      },
      expect: () => [
        isA<SlotsLoading>(),
        _loaded({}),
        _loaded({'09:00'}),
      ],
      verify: (_) => expect(repo.watched, hasLength(1)),
    );

    blocTest<SlotsCubit, SlotsState>(
      'reports an error, and retries the same choice',
      build: () => SlotsCubit(repo),
      act: (cubit) async {
        cubit.watch('cairo_moqattam', _date);
        repo.failSlots(BookingFailure.noConnection);
        await pumpEventQueue();
        cubit.watch('cairo_moqattam', _date);
      },
      expect: () => [
        isA<SlotsLoading>(),
        _slotsFailed(BookingFailure.noConnection),
        isA<SlotsLoading>(),
      ],
      errors: () => [isA<BookingException>()],
    );

    blocTest<SlotsCubit, SlotsState>(
      'gives up waiting after the timeout',
      build: () =>
          SlotsCubit(repo, timeout: const Duration(milliseconds: 10)),
      act: (cubit) => cubit.watch('cairo_moqattam', _date),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<SlotsLoading>(),
        _slotsFailed(BookingFailure.noConnection),
      ],
    );

    blocTest<SlotsCubit, SlotsState>(
      'stops listening when the choice is cleared',
      build: () => SlotsCubit(repo),
      act: (cubit) => cubit
        ..watch('cairo_moqattam', _date)
        ..watch(null, null),
      expect: () => [isA<SlotsLoading>(), isA<SlotsIdle>()],
      verify: (_) => expect(repo.isWatched, isFalse),
    );
  });
}
