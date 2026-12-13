import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../domain/models/booking_details.dart';
import '../booking_formatters.dart';

/// Shows the confirmation for a booking that has been saved.
Future<void> showBookingSuccessSheet(
  BuildContext context,
  BookingDetails details,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    barrierColor: const Color(0x80000000),
    constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => BookingSuccessSheet(details: details),
  );
}

class BookingSuccessSheet extends StatelessWidget {
  const BookingSuccessSheet({super.key, required this.details});

  final BookingDetails details;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.successContainer,
                child: Icon(
                  Icons.check_circle,
                  size: 28,
                  color: AppColors.success,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'تم حجز موعدك بنجاح',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(color: AppColors.text),
            ),
            const SizedBox(height: 12),
            Text(
              'يرجى الاحتفاظ بتفاصيل الموعد وإبرازها عند الوصول إلى الفرع '
              'قبل الموعد بـ 10 دقائق',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            _DetailsCard(details: details),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('حسناً'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.details});

  final BookingDetails details;

  @override
  Widget build(BuildContext context) {
    final divider = Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Divider(
        height: 1,
        thickness: 1,
        color: AppColors.border.withValues(alpha: 0.6),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        border: Border.all(color: AppColors.border),
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      child: Column(
        children: [
          _DetailRow(
            label: 'الرقم القومي',
            value: BookingFormatters.maskedNationalId(details.nationalId),
            // Otherwise the bullets reorder the digits in right-to-left text.
            valueDirection: TextDirection.ltr,
          ),
          divider,
          _DetailRow(label: 'الفرع', value: details.branch.name),
          divider,
          _DetailRow(
            label: 'تاريخ الزيارة',
            value: BookingFormatters.date(details.date),
          ),
          divider,
          _DetailRow(
            label: 'الموعد',
            value: BookingFormatters.time(details.time),
            valueColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

/// Label on the right, value on the left.
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.text,
    this.valueDirection,
  });

  final String label;
  final String value;
  final Color valueColor;
  final TextDirection? valueDirection;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              value,
              textDirection: valueDirection,
              style: textTheme.labelLarge?.copyWith(color: valueColor),
            ),
          ),
        ),
      ],
    );
  }
}
