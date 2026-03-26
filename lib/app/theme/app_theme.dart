import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const _rose = Color(0xFFE48393);
  static const _cream = Color(0xFFFFF9F5);
  static const _ink = Color(0xFF33272A);
  static const _mint = Color(0xFFA9D5C1);
  static const _peach = Color(0xFFFFD7C7);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _rose,
      brightness: Brightness.light,
      primary: _rose,
      secondary: _mint,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Hiragino Sans GB',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _cream,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 64,
          fontWeight: FontWeight.w800,
          color: _ink,
        ),
        displaySmall: TextStyle(
          fontSize: 44,
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
        headlineSmall: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
        titleLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
        titleMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: _ink,
        ),
        titleSmall: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _ink,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          height: 1.5,
          color: Color(0xFF5D4B50),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: _ink,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        indicatorColor: _peach,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
    );
  }
}
