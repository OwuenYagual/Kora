import 'package:material_ui/material_ui.dart';

abstract final class DesignTokens {
  static const fontFamily = 'Roboto';

  static const space4 = 4.0;
  static const space8 = 8.0;
  static const space12 = 12.0;
  static const space16 = 16.0;
  static const space24 = 24.0;
  static const space32 = 32.0;
  static const horizontalMargin = 20.0;
  static const minimumTapTarget = 48.0;

  static const sectionTitle = TextStyle(
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
  );

  static const sectionSubtitle = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
  );

  static const body = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation.weight(400)],
  );

  static const action = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
  );
}
