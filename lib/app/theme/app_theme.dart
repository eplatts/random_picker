import 'package:flutter/material.dart';

/// Material 3 themes generated from the app's seed color.
///
/// See docs/DESIGN.md for the palette rationale. The amber tertiary color is
/// the "pick" accent: the Pick button and the result highlight.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF6C4DF6);
  static const Color _pickAccent = Color(0xFFFFB300);
  static const Color _onPickAccent = Color(0xFF2B1D00);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    ).copyWith(tertiary: _pickAccent, onTertiary: _onPickAccent);
    return ThemeData(colorScheme: colorScheme, fontFamily: 'Inter');
  }
}
