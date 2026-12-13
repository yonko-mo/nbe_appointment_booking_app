import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import 'field_shell.dart';

class NationalIdField extends StatelessWidget {
  const NationalIdField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.error,
    required this.locked,
  });

  static const int length = 14;

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? error;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final typed = controller.text.length;
    final counterColor = error != null
        ? AppColors.error
        : typed == length
        ? AppColors.primary
        : AppColors.textSecondary;

    return FieldShell(
      label: 'الرقم القومي',
      helper: 'يُسمح بحجز قادم واحد فقط لكل رقم قومي',
      error: error,
      locked: locked,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        enabled: !locked,
        keyboardType: TextInputType.number,
        // Digits read left to right, and the design aligns them to the left.
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.left,
        style: textTheme.bodyLarge?.copyWith(color: AppColors.text),
        inputFormatters: [
          // Western, Arabic-Indic and Persian digits.
          FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
          LengthLimitingTextInputFormatter(length),
        ],
        decoration: bookingFieldDecoration(
          icon: Icons.badge_outlined,
          hasError: error != null,
          hintText: 'أدخل $length رقماً',
          enabled: !locked,
          suffix: Padding(
            padding: const EdgeInsetsDirectional.only(start: 8, end: 12),
            child: Center(
              widthFactor: 1,
              child: Text(
                '$typed/$length',
                textDirection: TextDirection.ltr,
                style: textTheme.labelSmall?.copyWith(color: counterColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
