import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/static_branches.dart';
import '../../domain/booking_schedule.dart';
import '../../domain/repos/booking_repo.dart';
import '../cubits/booking_cubit.dart';
import '../cubits/booking_state.dart';
import '../cubits/slots_cubit.dart';
import '../cubits/slots_state.dart';
import 'booking_view.dart';
import 'widgets/booking_success_sheet.dart';

/// Connects [BookingView] to the cubits.
class BookingPage extends StatelessWidget {
  const BookingPage({super.key, required this.repo, this.schedule});

  final BookingRepo repo;

  /// Defaults to the real clock.
  final BookingSchedule? schedule;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SlotsCubit(repo)),
        BlocProvider(create: (_) => BookingCubit(repo)),
      ],
      child: _BookingForm(schedule: schedule),
    );
  }
}

class _BookingForm extends StatefulWidget {
  const _BookingForm({required this.schedule});

  final BookingSchedule? schedule;

  @override
  State<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<_BookingForm> {
  /// A new value gives an empty form.
  int _form = 0;

  Future<void> _onBookingState(BuildContext context, BookingState state) async {
    if (state is! BookingSuccess) return;
    await showBookingSuccessSheet(context, state.details);
    if (!context.mounted) return;
    context.read<BookingCubit>().reset();
    context.read<SlotsCubit>().watch(null, null);
    setState(() => _form++);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BookingCubit, BookingState>(
      listener: _onBookingState,
      builder: (context, booking) => BlocBuilder<SlotsCubit, SlotsState>(
        builder: (context, slots) => BookingView(
          key: ValueKey(_form),
          branches: staticBranches,
          schedule: widget.schedule,
          // After success, the chosen slot is taken by this very booking.
          takenSlots: slots is SlotsLoaded && booking is! BookingSuccess
              ? slots.taken
              : const {},
          slotsLoading: slots is SlotsLoading,
          slotsError: slots is SlotsFailure ? slots.message : null,
          isSubmitting: booking is BookingSubmitting,
          failureMessage: booking is BookingFailed ? booking.message : null,
          onSelectionChanged: (branch, date) =>
              context.read<SlotsCubit>().watch(branch?.id, date),
          onEdited: context.read<BookingCubit>().reset,
          onSubmit: context.read<BookingCubit>().submit,
        ),
      ),
    );
  }
}
