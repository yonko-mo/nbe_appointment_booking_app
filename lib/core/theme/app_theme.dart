import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text_theme.dart';

abstract final class AppTheme {
  static final ThemeData light = _build();

  static ThemeData _build() {
    final textTheme = AppTextTheme.build();

    return ThemeData(
      colorScheme: _colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarThemeData(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: AppColors.text),
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      inputDecorationTheme: _inputTheme(textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _buttonStyle(textTheme),
      ),
    );
  }

  static const ColorScheme _colorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.surface,
    primaryContainer: AppColors.brandGreen,
    onPrimaryContainer: AppColors.surface,
    secondary: AppColors.secondary,
    onSecondary: AppColors.surface,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    error: AppColors.error,
    onError: AppColors.surface,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textSecondary,
    surfaceContainerLow: AppColors.surfaceSoft,
    surfaceContainerHighest: AppColors.surfaceDisabled,
    outline: AppColors.outline,
    outlineVariant: AppColors.border,
  );

  /// White fields, 12 px corners, 1 px border (2 px on error), 50 px high.
  static InputDecorationThemeData _inputTheme(TextTheme textTheme) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final helper = textTheme.labelSmall?.copyWith(
      color: AppColors.textSecondary,
    );
    final iconColor = WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.error)
          ? AppColors.error
          : AppColors.textSecondary,
    );

    return InputDecorationThemeData(
      filled: true,
      fillColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? AppColors.surfaceSoft
            : AppColors.surface,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      hintStyle: textTheme.bodyLarge?.copyWith(
        color: AppColors.textSecondary.withValues(alpha: 0.6),
      ),
      helperStyle: helper,
      counterStyle: helper,
      errorStyle: textTheme.labelSmall?.copyWith(color: AppColors.error),
      prefixIconColor: iconColor,
      suffixIconColor: iconColor,
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      disabledBorder: border(AppColors.border),
      // The design has no focused frame. It names the primary color; the
      // 2 px width is Material's default.
      focusedBorder: border(AppColors.primary, 2),
      errorBorder: border(AppColors.error, 2),
      focusedErrorBorder: border(AppColors.error, 2),
    );
  }

  static ButtonStyle _buttonStyle(TextTheme textTheme) {
    return ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.surface,
      // The design draws the disabled button at 60% opacity.
      disabledBackgroundColor: AppColors.surfaceDisabled.withValues(alpha: 0.6),
      disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
      minimumSize: const Size(64, 48),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      elevation: 1,
      shadowColor: const Color(0x0D000000),
      textStyle: textTheme.labelLarge,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    );
  }
}
