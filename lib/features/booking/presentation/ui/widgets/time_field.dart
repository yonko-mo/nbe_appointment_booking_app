import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../domain/booking_schedule.dart';
import '../booking_formatters.dart';
import 'booking_dropdown.dart';
import 'field_shell.dart';

class TimeField extends StatelessWidget {
  const TimeField({
    super.key,
    required this.selected,
    required this.takenSlots,
    required this.ready,
    this.loading = false,
    this.failed = false,
    required this.onChanged,
    required this.error,
    required this.locked,
  });

  final String? selected;

  /// Slots already booked for the chosen branch and date.
  final Set<String> takenSlots;

  /// True once a branch and a date are chosen.
  final bool ready;

  /// The taken slots are still loading.
  final bool loading;

  /// The taken slots could not be loaded; [error] says why.
  final bool failed;
  final ValueChanged<String?> onChanged;
  final String? error;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final full = ready && BookingSchedule.slots.every(takenSlots.contains);
    final canChoose = ready && !loading && !failed && !full && !locked;

    return FieldShell(
      label: 'الموعد المتاح',
      helper: 'ساعات العمل من 9 صباحًا إلى 3 عصرًا',
      error: error,
      locked: locked,
      child: BookingDropdown<String>(
        icon: Icons.schedule,
        value: selected,
        placeholder: ready && loading
            ? 'جاري تحميل المواعيد...'
            : full
            ? 'لا توجد مواعيد متاحة'
            : ready
            ? 'اختر الموعد'
            : 'اختر الفرع والتاريخ أولاً',
        hasError: error != null,
        // A full day is not faded: the design shows it on white.
        dimmed: locked || !ready || loading,
        fillColor: full && !locked ? AppColors.surface : null,
        onChanged: canChoose ? onChanged : null,
        values: BookingSchedule.slots,
        labelOf: BookingFormatters.time,
        isValueEnabled: (slot) => !takenSlots.contains(slot),
      ),
    );
  }
}
