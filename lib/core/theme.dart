import 'package:flutter/material.dart';
import 'constants.dart';

class AppTheme {
  static ThemeData light() {
    const bg = Color(0xFFEEF4FF);
    const srf = Color(0xFFFFFFFF);
    const tx = Color(0xFF0F172A);
    const bd = Color(0x1F0F172A);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppPalette.pri,
        brightness: Brightness.light,
        primary: AppPalette.pri,
        secondary: AppPalette.pri2,
        surface: srf,
        error: AppPalette.dng,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF8FAFF),
        foregroundColor: tx,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: TextStyle(
          color: tx,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: srf,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: bd),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFF),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: bd),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: bd),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppPalette.pri, width: 1.4),
        ),
      ),
      dividerTheme: const DividerThemeData(color: bd, thickness: 1),
    );
  }

  static ThemeData dark() {
    const bg = Color(0xFF060A14);
    const srf = Color(0xFF0D1426);
    const tx = Color(0xFFF8FAFC);
    const bd = Color(0x2994A3B8);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppPalette.priDark,
        brightness: Brightness.dark,
        primary: AppPalette.priDark,
        secondary: AppPalette.pri2,
        surface: srf,
        error: AppPalette.dngDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF070B16),
        foregroundColor: tx,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: TextStyle(
          color: tx,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: srf,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: bd),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF050912),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: bd),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: bd),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppPalette.priDark, width: 1.4),
        ),
      ),
      dividerTheme: const DividerThemeData(color: bd, thickness: 1),
    );
  }
}
