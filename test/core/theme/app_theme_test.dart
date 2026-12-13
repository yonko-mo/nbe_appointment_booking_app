import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nbe_appointment_booking_app/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses the Figma colors and a white header', () {
    final theme = AppTheme.light;
    expect(theme.colorScheme.primary, const Color(0xFF00492F));
    expect(theme.colorScheme.primaryContainer, const Color(0xFF006341));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF7FAF5));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFFFFFFFF));
  });

  test('each text style has the Figma size and loads its real weight', () {
    final text = AppTheme.light.textTheme;
    void check(TextStyle? style, double size, double line, String family) {
      expect(style?.fontSize, size);
      expect(style!.height! * size, closeTo(line, 0.001));
      expect(style.fontFamily, 'IBMPlexSansArabic_$family');
    }

    check(text.headlineLarge, 28, 36, '700');
    check(text.headlineMedium, 22, 30, '700');
    check(text.titleLarge, 18, 26, '600');
    check(text.titleMedium, 16, 24, '600');
    check(text.bodyLarge, 16, 24, 'regular');
    check(text.bodyMedium, 14, 22, 'regular');
    check(text.labelLarge, 15, 20, '600');
    check(text.labelMedium, 13, 18, '500');
    check(text.labelSmall, 12, 16, '500');
  });
}
