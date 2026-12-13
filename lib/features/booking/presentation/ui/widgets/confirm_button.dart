import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';

/// Stays enabled so that a tap can point out missing fields. It only locks
/// while a booking is being sent.
class ConfirmButton extends StatelessWidget {
  const ConfirmButton({
    super.key,
    required this.isSubmitting,
    required this.onPressed,
  });

  final bool isSubmitting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isSubmitting ? null : onPressed,
      style: isSubmitting
          ? ElevatedButton.styleFrom(
              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.9),
              disabledForegroundColor: AppColors.surface,
            )
          : null,
      child: isSubmitting
          ? const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                ),
                SizedBox(width: 8),
                Flexible(child: Text('جاري تأكيد الحجز...')),
              ],
            )
          : const Text('تأكيد الحجز'),
    );
  }
}
