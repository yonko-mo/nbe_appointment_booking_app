import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/booking_exception.dart';
import '../../domain/repos/booking_repo.dart';
import 'slots_state.dart';

class SlotsCubit extends Cubit<SlotsState> {
  SlotsCubit(this._repo, {this.timeout = const Duration(seconds: 10)})
    : super(const SlotsIdle());

  final BookingRepo _repo;

  /// How long to wait for the first answer before reporting no connection.
  final Duration timeout;

  (String, DateTime)? _selection;
  StreamSubscription<Set<String>>? _subscription;
  Timer? _timer;

  /// Follows the taken slots of [branchId] on [date]. Asking for the same ones
  /// again does nothing, unless loading them failed.
  void watch(String? branchId, DateTime? date) {
    final selection = branchId == null || date == null
        ? null
        : (branchId, date);
    if (selection == _selection && state is! SlotsFailure) return;
    _selection = selection;
    _stop();

    if (selection == null) {
      emit(const SlotsIdle());
      return;
    }
    emit(const SlotsLoading());
    // The listener stays on, so a late answer still replaces this failure.
    _timer = Timer(
      timeout,
      () => emit(SlotsFailure(BookingFailure.noConnection.message)),
    );
    _subscription = _repo
        .watchTakenSlots(branchId: selection.$1, date: selection.$2)
        .listen(
          (taken) {
            _timer?.cancel();
            emit(SlotsLoaded(taken));
          },
          onError: (Object error, StackTrace stackTrace) {
            _timer?.cancel();
            addError(error, stackTrace);
            emit(
              SlotsFailure(
                error is BookingException
                    ? error.message
                    : BookingFailure.unknown.message,
              ),
            );
          },
        );
  }

  void _stop() {
    _timer?.cancel();
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  Future<void> close() {
    _stop();
    return super.close();
  }
}
