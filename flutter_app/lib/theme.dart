import 'package:flutter/material.dart';

class AppColors {
  static const green = Color(0xFF1B5E37);
  static const greenDark = Color(0xFF174D2E);
  static const greenLight = Color(0xFF2E7D4F);
  static const bg = Color(0xFFEEF3EE);
  static const gold = Color(0xFFE0B341);
  static const goldBg = Color(0xFFFFF6DA);
  static const text = Color(0xFF1F2A24);
  static const muted = Color(0xFF6B7A70);
  static const border = Color(0xFFD5DFD7);
  static const red = Color(0xFFC62828);
  static const blueBg = Color(0xFFDCE8FA);
  static const blue = Color(0xFF2B55A3);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.green, primary: AppColors.green);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.green,
        elevation: 0,
        scrolledUnderElevation: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.green, width: 1.6)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.green,
          side: const BorderSide(color: AppColors.green),
          minimumSize: const Size(0, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
    ),
  );
}
