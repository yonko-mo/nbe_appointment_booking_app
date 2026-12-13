import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/helper/validators.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../domain/booking_schedule.dart';
import '../../domain/models/booking_details.dart';
import '../../domain/models/branch.dart';
import 'widgets/booking_header.dart';
import 'widgets/booking_notices.dart';
import 'widgets/branch_field.dart';
import 'widgets/confirm_button.dart';
import 'widgets/date_field.dart';
import 'widgets/national_id_field.dart';
import 'widgets/time_field.dart';

/// The booking form.
///
/// It only collects and checks input. Everything that depends on a backend is
/// passed in, so the screen knows nothing about where bookings are stored.
class BookingView extends StatefulWidget {
  const BookingView({
    super.key,
    required this.branches,
    this.schedule,
    this.takenSlots = const {},
    this.slotsLoading = false,
    this.slotsError,
    this.onSelectionChanged,
    this.onEdited,
    this.isSubmitting = false,
    this.failureMessage,
    this.onSubmit,
  });

  /// The branches the user can choose from.
  final List<Branch> branches;

  /// Defaults to the real clock.
  final BookingSchedule? schedule;

  /// Booked slots for the chosen branch and date.
  final Set<String> takenSlots;

  /// True until [takenSlots] is known; no time can be chosen meanwhile.
  final bool slotsLoading;

  /// Why [takenSlots] could not be loaded.
  final String? slotsError;

  /// Called when the user chooses a branch or a date.
  final void Function(Branch? branch, DateTime? date)? onSelectionChanged;

  /// Called when the user changes the input or confirms again, so that an
  /// earlier [failureMessage] no longer applies.
  final VoidCallback? onEdited;

  /// Locks the form and shows progress.
  final bool isSubmitting;

  /// Why the last booking attempt failed.
  final String? failureMessage;

  /// Called with valid input when the user confirms.
  final ValueChanged<BookingDetails>? onSubmit;

  @override
  State<BookingView> createState() => _BookingViewState();
}

class _BookingViewState extends State<BookingView> {
  /// The smallest visible height at which the header is kept in place.
  static const double _minPinHeight = 440;

  static const String _branchRequired = 'يرجى اختيار الفرع';
  static const String _dateRequired =
      'يرجى اختيار تاريخ الزيارة (من الأحد إلى الخميس)';
  static const String _timeRequired = 'يرجى اختيار الموعد المتاح';
  static const String _timeRequiredDayFull =
      'يرجى اختيار الموعد المتاح — لا توجد مواعيد متاحة حالياً';
  static const String _fixFields =
      'يرجى تصحيح الحقول المحددة أدناه. لا يمكن إنشاء أكثر من حجز لنفس الرقم '
      'القومي أو حجز موعد محجوز مسبقاً.';

  late final BookingSchedule _schedule = widget.schedule ?? BookingSchedule();
  final TextEditingController _nationalId = TextEditingController();

  Branch? _branch;
  DateTime? _date;
  String? _time;

  /// Errors appear after the first tap on confirm, then update as the user
  /// fixes them.
  bool _showErrors = false;

  @override
  void didUpdateWidget(BookingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Someone else may have booked the chosen slot meanwhile. While submitting,
    // the slot that appears as taken may be this very booking.
    if (!widget.isSubmitting && widget.takenSlots.contains(_time)) {
      _time = null;
    }
  }

  @override
  void dispose() {
    _nationalId.dispose();
    super.dispose();
  }

  String? get _nationalIdError =>
      Validators.validateNationalId(_nationalId.text, today: _schedule.today);

  String? get _branchError => _branch == null ? _branchRequired : null;

  // A chosen date can stop being bookable if the app stays open past midnight.
  String? get _dateError {
    final date = _date;
    if (date != null && _schedule.isBookable(date)) return null;
    return _dateRequired;
  }

  /// A branch and a date are chosen, and every slot of that day is taken.
  bool get _dayIsFull =>
      _branch != null &&
      _date != null &&
      BookingSchedule.slots.every(widget.takenSlots.contains);

  String? get _timeError {
    if (_time != null) return null;
    return _dayIsFull ? _timeRequiredDayFull : _timeRequired;
  }

  bool get _isValid =>
      _nationalIdError == null &&
      _branchError == null &&
      _dateError == null &&
      _timeError == null;

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final dates = _schedule.bookableDates;
    final current = _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: dates.contains(current) ? current : dates.first,
      firstDate: dates.first,
      lastDate: dates.last,
      currentDate: _schedule.today,
      selectableDayPredicate: _schedule.isBookable,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked == null || !mounted) return;
    if (picked != _date) {
      setState(() {
        _date = picked;
        _time = null;
      });
      widget.onEdited?.call();
    }
    widget.onSelectionChanged?.call(_branch, _date);
  }

  void _confirm() {
    FocusScope.of(context).unfocus();
    setState(() => _showErrors = true);
    widget.onEdited?.call();
    // Confirming again retries slots that failed to load.
    if (widget.slotsError != null) {
      widget.onSelectionChanged?.call(_branch, _date);
    }
    if (!_isValid) return;
    widget.onSubmit?.call(
      BookingDetails(
        nationalId: Validators.toWesternDigits(_nationalId.text),
        branch: _branch!,
        date: _date!,
        time: _time!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.isSubmitting;
    final showErrors = _showErrors && !locked;
    // The server's reason says more than the general hint about the fields.
    final failure = locked
        ? null
        : widget.failureMessage ??
              (showErrors && !_isValid ? _fixFields : null);

    return Scaffold(
      // White behind the status bar, so scrolled content never runs under it.
      backgroundColor: AppColors.surface,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: AppColors.background,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // The header stays put only where it leaves the form enough
                // room. On short screens (landscape, a small phone with the
                // keyboard open, very large text) it scrolls away instead.
                final pinHeader =
                    constraints.maxHeight >=
                    MediaQuery.textScalerOf(context).scale(_minPinHeight);
                const header = BookingHeader();

                return CustomScrollView(
                  slivers: [
                    pinHeader
                        ? const PinnedHeaderSliver(child: header)
                        : const SliverToBoxAdapter(child: header),
                    SliverToBoxAdapter(
                      child: _body(
                        failure: failure,
                        locked: locked,
                        showErrors: showErrors,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _body({
    required String? failure,
    required bool locked,
    required bool showErrors,
  }) {
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (failure != null) ...[
                  FailureBanner(message: failure),
                  const SizedBox(height: 24),
                ],
                _form(locked: locked, showErrors: showErrors),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _form({required bool locked, required bool showErrors}) {
    const gap = SizedBox(height: 24);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NationalIdField(
            controller: _nationalId,
            onChanged: (_) {
              setState(() {});
              widget.onEdited?.call();
            },
            error: showErrors ? _nationalIdError : null,
            locked: locked,
          ),
          gap,
          BranchField(
            branches: widget.branches,
            selected: _branch,
            onChanged: (branch) {
              if (branch != _branch) {
                setState(() {
                  _branch = branch;
                  _time = null;
                });
                widget.onEdited?.call();
              }
              widget.onSelectionChanged?.call(_branch, _date);
            },
            error: showErrors ? _branchError : null,
            locked: locked,
          ),
          gap,
          DateField(
            date: _date,
            onTap: _pickDate,
            error: showErrors ? _dateError : null,
            locked: locked,
          ),
          gap,
          TimeField(
            selected: _time,
            takenSlots: widget.takenSlots,
            ready: _branch != null && _date != null,
            full: _dayIsFull,
            loading: widget.slotsLoading,
            failed: widget.slotsError != null,
            onChanged: (time) {
              setState(() => _time = time);
              widget.onEdited?.call();
            },
            error: locked
                ? null
                : widget.slotsError ?? (showErrors ? _timeError : null),
            locked: locked,
          ),
          const SizedBox(height: 32),
          ConfirmButton(isSubmitting: locked, onPressed: _confirm),
          // The design shows no box under the button next to field errors.
          if (locked)
            const _BottomNotice.checking()
          else if (!showErrors || _isValid)
            const _BottomNotice.arriveEarly(),
        ],
      ),
    );
  }
}

/// The note under the confirm button.
class _BottomNotice extends StatelessWidget {
  const _BottomNotice.checking()
    : icon = Icons.sync,
      text = 'جاري التحقق من الرقم القومي وتوفر الموعد، يرجى الانتظار...';

  const _BottomNotice.arriveEarly()
    : icon = Icons.verified_user_outlined,
      text =
          'يرجى الحضور قبل الموعد بـ 10 دقائق مع إحضار بطاقة الرقم القومي '
          'السارية.';

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: NoticeBox(icon: icon, text: text),
    );
  }
}
