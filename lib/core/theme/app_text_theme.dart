import 'package:material_ui/material_ui.dart';

/// IBM Plex Sans Arabic in the sizes and weights of the Figma design system.
///
/// The font is bundled with the app (see `pubspec.yaml`), one file per weight:
/// 400, 500, 600 and 700. Each weight is a real font file, so a style must use
/// one of these four weights to avoid a synthesized bold.
abstract final class AppTextTheme {
  static const String fontFamily = 'IBMPlexSansArabic';

  static TextTheme build() {
    return TextTheme(
      // Styles named in the design system: size / line height.
      headlineLarge: _style(FontWeight.w700, 28, 36),
      headlineMedium: _style(FontWeight.w700, 22, 30),
      titleLarge: _style(FontWeight.w600, 18, 26),
      titleMedium: _style(FontWeight.w600, 16, 24),
      bodyLarge: _style(FontWeight.w400, 16, 24),
      bodyMedium: _style(FontWeight.w400, 14, 22),
      labelLarge: _style(FontWeight.w600, 15, 20),
      labelMedium: _style(FontWeight.w500, 13, 18),
      labelSmall: _style(FontWeight.w500, 12, 16),
      // Not in the design: Material's own sizes and weights, same font.
      displayLarge: _family(FontWeight.w400),
      displayMedium: _family(FontWeight.w400),
      displaySmall: _family(FontWeight.w400),
      headlineSmall: _family(FontWeight.w400),
      titleSmall: _family(FontWeight.w500),
      bodySmall: _family(FontWeight.w400),
    );
  }

  static TextStyle _style(FontWeight weight, double size, double lineHeight) {
    return TextStyle(
      fontFamily: fontFamily,
      fontWeight: weight,
      fontSize: size,
      height: lineHeight / size,
      letterSpacing: 0,
    );
  }

  static TextStyle _family(FontWeight weight) =>
      TextStyle(fontFamily: fontFamily, fontWeight: weight);
}
