import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nbe_appointment_booking_app/core/theme/app_colors.dart';
import 'package:nbe_appointment_booking_app/core/theme/app_text_theme.dart';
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

  // Material colors every text style with onSurface, the design's text color,
  // so the text theme needs no color of its own.
  test('text is the design text color by default', () {
    final text = AppTheme.light.textTheme;
    for (final style in [text.bodyLarge, text.bodyMedium, text.labelMedium]) {
      expect(style?.color, AppColors.text);
    }
  });

  test('each text style has the Figma size and one of the bundled weights', () {
    final text = AppTheme.light.textTheme;
    void check(TextStyle? style, double size, double line, FontWeight weight) {
      expect(style?.fontSize, size);
      expect(style!.height! * size, closeTo(line, 0.001));
      expect(style.fontFamily, 'IBMPlexSansArabic');
      expect(style.fontWeight, weight);
    }

    check(text.headlineLarge, 28, 36, FontWeight.w700);
    check(text.headlineMedium, 22, 30, FontWeight.w700);
    check(text.titleLarge, 18, 26, FontWeight.w600);
    check(text.titleMedium, 16, 24, FontWeight.w600);
    check(text.bodyLarge, 16, 24, FontWeight.w400);
    check(text.bodyMedium, 14, 22, FontWeight.w400);
    check(text.labelLarge, 15, 20, FontWeight.w600);
    check(text.labelMedium, 13, 18, FontWeight.w500);
    check(text.labelSmall, 12, 16, FontWeight.w500);
  });

  // Nothing is downloaded: the font ships inside the app.
  test('the font is bundled in all four weights, with its license', () async {
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final family = manifest.cast<Map<String, dynamic>>().singleWhere(
      (entry) => entry['family'] == AppTextTheme.fontFamily,
    );
    final files = {
      for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>())
        font['weight'] as int: font['asset'] as String,
    };

    expect(files.keys, unorderedEquals([400, 500, 600, 700]));
    for (final asset in files.values) {
      final bytes = await rootBundle.load(asset);
      // Every TrueType file starts with version 1.0: 00 01 00 00.
      expect(bytes.getUint32(0), 0x00010000, reason: asset);
    }
    expect(
      await rootBundle.loadString('assets/fonts/ibm_plex_sans_arabic/OFL.txt'),
      contains('SIL Open Font License, Version 1.1'),
    );
  });
}
