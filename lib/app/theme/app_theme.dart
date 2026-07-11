import 'package:flutter/material.dart';

/// Material 3 themes generated from the app's seed color.
///
/// See docs/DESIGN.md for the palette rationale. The amber "pick" accent
/// is introduced alongside the pick feature (PBI-6).
abstract final class AppTheme {
  static const Color _seed = Color(0xFF6C4DF6);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colorScheme,
      fontFamily: 'Inter',
    );
  }
}
