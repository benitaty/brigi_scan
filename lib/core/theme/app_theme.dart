import 'package:flutter/material.dart';

class AppColors {
  static const vertForet = Color(0xFF2F6B4F);
  static const vertMenthe = Color(0xFFE3F0E6);
  static const jauneDrone = Color(0xFFF2B01E);
  static const creme = Color(0xFFF6F4EC);
  static const texte = Color(0xFF1F2A24);
}

class AppTheme {
  static final clair = _creer(Brightness.light);
  static final sombre = _creer(Brightness.dark);

  static ThemeData _creer(Brightness mode) {
    final estSombre = mode == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.vertForet,
        brightness: mode,
        primary: estSombre ? const Color(0xFF5FBF8F) : AppColors.vertForet,
        surface: estSombre ? const Color(0xFF121A16) : AppColors.creme,
        onSurface: estSombre ? const Color(0xFFE8F0EA) : AppColors.texte,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}