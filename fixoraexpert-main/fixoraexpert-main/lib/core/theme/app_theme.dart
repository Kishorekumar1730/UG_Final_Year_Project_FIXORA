import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_theme.dart';
import '../../theme/fixora_typography.dart';

class AppTheme {
  static ThemeData get darkTheme => FixoraTheme.darkTheme;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF6F7F9),
      primaryColor: FixoraColors.primaryAccent,
      canvasColor: const Color(0xFFF6F7F9),
      cardColor: const Color(0xFFFFFFFF),
      textTheme: FixoraTypography.textTheme.apply(
        bodyColor: const Color(0xFF101214),
        displayColor: const Color(0xFF101214),
      ),
      colorScheme: const ColorScheme.light(
        primary: FixoraColors.primaryAccent,
        secondary: FixoraColors.accentLight,
        tertiary: FixoraColors.accentDark,
        surface: Color(0xFFFFFFFF),
        error: FixoraColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Color(0xFF101214),
        onError: Colors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: FixoraColors.secondaryBackground,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: FixoraColors.primaryAccent),
        titleTextStyle: FixoraTypography.titleMedium.copyWith(
          color: Colors.white,
          letterSpacing: 0.6,
        ),
      ),
      dividerColor: const Color(0xFFE2E5EA),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFFFFFF),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E5EA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E5EA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: FixoraColors.primaryAccent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FixoraColors.error),
        ),
        hintStyle: const TextStyle(color: Color(0xFF737B83), fontSize: 14),
        labelStyle: const TextStyle(color: Color(0xFF5A626A), fontSize: 14),
      ),
    );
  }
}
