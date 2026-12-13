import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/booking_exception.dart';
import '../../domain/models/booking_details.dart';
import '../../domain/repos/booking_repo.dart';
import 'booking_state.dart';

class BookingCubit extends Cubit<BookingState> {
  BookingCubit(this._repo) : super(const BookingInitial());

  final BookingRepo _repo;

  Future<void> submit(BookingDetails details) async {
    if (state is BookingSubmitting) return;
    emit(const BookingSubmitting());
    try {
      final booked = await _repo.book(details);
      if (!isClosed) emit(BookingSuccess(booked));
    } on BookingException catch (error) {
      if (!isClosed) emit(BookingFailed(error.message));
    } catch (error, stackTrace) {
      // Anything unexpected must still end the loading state.
      if (isClosed) return;
      addError(error, stackTrace);
      emit(BookingFailed(BookingFailure.unknown.message));
    }
  }

  /// Forgets the last result, once the user changes something.
  void reset() {
    if (state is! BookingSubmitting) emit(const BookingInitial());
  }
}
