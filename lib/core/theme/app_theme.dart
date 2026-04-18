import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const String _fontFamily = 'OpenDyslexic';

  static ThemeData get cream => _build(
        background: const Color(0xFFFFF8F0),
        surface: const Color(0xFFFFF3E4),
        primary: const Color(0xFF5B4FCF),
        onBackground: const Color(0xFF1A1A2E),
        brightness: Brightness.light,
      );

  static ThemeData get dark => _build(
        background: const Color(0xFF1A1A2E),
        surface: const Color(0xFF23233A),
        primary: const Color(0xFF9B8FFF),
        onBackground: const Color(0xFFF0EDFF),
        brightness: Brightness.dark,
      );

  static ThemeData get pastel => _build(
        background: const Color(0xFFEFF7FB),
        surface: const Color(0xFFDEF0F8),
        primary: const Color(0xFF3A8FC7),
        onBackground: const Color(0xFF1A2A3A),
        brightness: Brightness.light,
      );

  static ThemeData _build({
    required Color background,
    required Color surface,
    required Color primary,
    required Color onBackground,
    required Brightness brightness,
  }) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      surface: background,
      onSurface: onBackground,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: _fontFamily,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(88, 56),
          textStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 18),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(88, 56),
          textStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 16),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(),
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(fontFamily: _fontFamily, color: onBackground),
        displayMedium: TextStyle(fontFamily: _fontFamily, color: onBackground),
        headlineLarge: TextStyle(fontFamily: _fontFamily, color: onBackground),
        headlineMedium: TextStyle(fontFamily: _fontFamily, color: onBackground),
        titleLarge: TextStyle(fontFamily: _fontFamily, color: onBackground),
        bodyLarge: TextStyle(fontFamily: _fontFamily, color: onBackground),
        bodyMedium: TextStyle(fontFamily: _fontFamily, color: onBackground),
      ),
    );
  }
}
