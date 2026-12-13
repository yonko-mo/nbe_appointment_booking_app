import 'package:material_ui/material_ui.dart';

/// Corner radii from the Figma design system.
abstract final class AppRadii {
  /// Fields, buttons and the boxes around the form.
  static const double field = 12;
  static const BorderRadius fieldBorder = BorderRadius.all(
    Radius.circular(field),
  );
}

abstract final class AppLayout {
  /// The form and the success sheet stop growing at this width.
  static const double maxContentWidth = 448;
}
