import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../booking_formatters.dart';
import 'field_shell.dart';

/// Looks like a field and opens the date picker when tapped.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.date,
    required this.onTap,
    required this.error,
    required this.locked,
  });

  final DateTime? date;
  final VoidCallback onTap;
  final String? error;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final date = this.date;

    return FieldShell(
      label: 'تاريخ الزيارة',
      helper: 'متاح من الأحد إلى الخميس فقط (الجمعة والسبت إجازة رسمية)',
      error: error,
      locked: locked,
      child: Semantics(
        button: true,
        enabled: !locked,
        child: InkWell(
          onTap: locked ? null : onTap,
          borderRadius: AppRadii.fieldBorder,
          child: InputDecorator(
            decoration: bookingFieldDecoration(
              icon: Icons.calendar_today_outlined,
              hasError: error != null,
              enabled: !locked,
              suffix: const Padding(
                padding: EdgeInsetsDirectional.only(start: 8, end: 12),
                child: Icon(
                  Icons.keyboard_arrow_down,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            child: Text(
              date == null
                  ? 'اختر تاريخ الزيارة'
                  : BookingFormatters.date(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyLarge?.copyWith(
                color: date == null ? AppColors.textSecondary : AppColors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
