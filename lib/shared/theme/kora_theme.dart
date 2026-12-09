import 'package:material_ui/material_ui.dart';

import 'design_tokens.dart';

abstract final class KoraTheme {
  static const _seed = Color(0xFF5F4393);

  static final light = _build(
    ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
      surface: const Color(0xFFFAF9FD),
      onSurface: const Color(0xFF252332),
      primary: _seed,
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: const Color(0xFFEBDDFC),
      onPrimaryContainer: const Color(0xFF32204C),
      error: const Color(0xFF941F3C),
    ),
  );

  static final dark = _build(
    ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF201E28),
      onSurface: const Color(0xFFF3EFF9),
      primary: const Color(0xFFD5BCFF),
      onPrimary: const Color(0xFF32204C),
      primaryContainer: const Color(0xFF443154),
      onPrimaryContainer: const Color(0xFFF4DDFF),
      error: const Color(0xFFFFAAC0),
    ),
  );

  static ThemeData _build(ColorScheme colors) => ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: DesignTokens.fontFamily,
    textTheme: const TextTheme(
      headlineSmall: DesignTokens.sectionTitle,
      titleLarge: DesignTokens.sectionSubtitle,
      bodyLarge: DesignTokens.body,
      labelLarge: DesignTokens.action,
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
  );
}
