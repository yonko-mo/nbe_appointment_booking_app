import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// IBM Plex Sans Arabic in the sizes and weights of the Figma design system.
///
/// google_fonts registers one font family per weight, so each style asks for
/// its weight here. Use these styles as they are: changing only the weight with
/// `copyWith` would fake the bold instead of loading the real font.
abstract final class AppTextTheme {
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
    return GoogleFonts.ibmPlexSansArabic(
      fontWeight: weight,
      fontSize: size,
      height: lineHeight / size,
      letterSpacing: 0,
    );
  }

  static TextStyle _family(FontWeight weight) =>
      GoogleFonts.ibmPlexSansArabic(fontWeight: weight);
}
