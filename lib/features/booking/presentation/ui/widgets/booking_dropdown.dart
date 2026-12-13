import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import 'field_shell.dart';

/// The dropdown used for the branch and the time. The arrow is at the end of
/// the field, which is the left side in Arabic.
class BookingDropdown<T> extends StatelessWidget {
  const BookingDropdown({
    super.key,
    required this.icon,
    required this.value,
    required this.values,
    required this.labelOf,
    required this.placeholder,
    required this.onChanged,
    required this.hasError,
    this.isValueEnabled,
    this.readPlaceholder = true,
    this.placeholderColor = AppColors.textSecondary,
    this.dimmed = false,
    this.fillColor,
  });

  final IconData icon;
  final T? value;
  final List<T> values;
  final String Function(T value) labelOf;
  final String placeholder;

  /// Null disables the dropdown.
  final ValueChanged<T?>? onChanged;
  final bool hasError;

  /// Values for which this returns false are listed but cannot be picked.
  final bool Function(T value)? isValueEnabled;

  /// False when the placeholder only repeats the field's label, so that
  /// screen readers do not say it twice.
  final bool readPlaceholder;
  final Color placeholderColor;

  /// Fades the field, as the design does while it cannot be used. An error
  /// frame is never faded.
  final bool dimmed;

  /// Overrides the theme's white / disabled fill.
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enabled = onChanged != null;
    final hint = ExcludeSemantics(
      excluding: !readPlaceholder,
      child: Text(
        placeholder,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodyLarge?.copyWith(color: placeholderColor),
      ),
    );
    Widget label(T value, {Color? color}) => Text(
      labelOf(value),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: color == null ? null : TextStyle(color: color),
    );

    // Material does not tell screen readers that an item is disabled, so they
    // would read a taken item like any other. Where some values can be
    // unavailable, each item states it, merged into Material's own node.
    Widget item(T option) {
      final isEnabled = isValueEnabled?.call(option) ?? true;
      final child = label(
        option,
        color: isEnabled
            ? null
            : AppColors.textSecondary.withValues(alpha: 0.4),
      );
      if (isValueEnabled == null) return child;
      return Semantics(enabled: isEnabled, child: child);
    }

    return Opacity(
      opacity: dimmed && !hasError ? 0.7 : 1,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        items: [
          for (final option in values)
            DropdownMenuItem(
              value: option,
              enabled: isValueEnabled?.call(option) ?? true,
              child: item(option),
            ),
        ],
        // Keeps the chosen value dark when the field is locked: the design
        // only fades it. Material marks the field as a button only through
        // the placeholder, so the chosen value says it too.
        selectedItemBuilder: (context) => [
          for (final item in values)
            Semantics(
              button: true,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: label(item, color: AppColors.text),
              ),
            ),
        ],
        onChanged: onChanged,
        hint: hint,
        disabledHint: value == null ? hint : null,
        isExpanded: true,
        style: textTheme.bodyLarge?.copyWith(color: AppColors.text),
        icon: const Icon(Icons.keyboard_arrow_down),
        iconEnabledColor: AppColors.textSecondary,
        dropdownColor: AppColors.surface,
        borderRadius: AppRadii.fieldBorder,
        menuMaxHeight: 320,
        decoration: bookingFieldDecoration(
          icon: icon,
          hasError: hasError,
          enabled: enabled,
        ).copyWith(fillColor: fillColor),
      ),
    );
  }
}
