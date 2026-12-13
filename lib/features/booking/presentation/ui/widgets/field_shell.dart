import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';

/// The label above a field and the helper or error line below it.
///
/// Screen readers get the whole field as one item: its label, its value or
/// placeholder, then the helper or error. Without this, TalkBack would read
/// the label as separate text and the control without its name.
class FieldShell extends StatelessWidget {
  const FieldShell({
    super.key,
    required this.label,
    required this.child,
    this.helper,
    this.error,
    this.locked = false,
  });

  final String label;
  final Widget child;
  final String? helper;
  final String? error;

  /// Dims the whole field and hides its helper while a booking is being sent.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Opacity(
      opacity: locked ? 0.75 : 1,
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(color: AppColors.text),
            ),
            const SizedBox(height: 4),
            child,
            if (error != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 14,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      error!,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (helper != null && !locked) ...[
              const SizedBox(height: 4),
              Text(
                helper!,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The decoration shared by all four fields: a leading icon (on the right in
/// Arabic) and a red frame on error. The rest comes from the theme.
InputDecoration bookingFieldDecoration({
  required IconData icon,
  required bool hasError,
  String? hintText,
  Widget? suffix,
  bool enabled = true,
}) {
  const errorFrame = OutlineInputBorder(
    borderRadius: AppRadii.fieldBorder,
    borderSide: BorderSide(color: AppColors.error, width: 2),
  );

  return InputDecoration(
    enabled: enabled,
    hintText: hintText,
    hintTextDirection: TextDirection.rtl,
    enabledBorder: hasError ? errorFrame : null,
    focusedBorder: hasError ? errorFrame : null,
    disabledBorder: hasError ? errorFrame : null,
    prefixIcon: Padding(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 1),
      child: Icon(
        icon,
        size: 24,
        color: hasError ? AppColors.error : AppColors.textSecondary,
      ),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 37, minHeight: 48),
    suffixIcon: suffix,
    suffixIconConstraints: const BoxConstraints(minHeight: 48),
  );
}
