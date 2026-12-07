import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'fixora_colors.dart';
import 'fixora_spacing.dart';
import 'fixora_typography.dart';

/// Master Material 3 ThemeData for FIXORA Expert (White & Violet).
abstract final class FixoraTheme {
  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.light(
      primary: FixoraColors.primaryAccent,
      onPrimary: FixoraColors.textOnAccent,
      secondary: FixoraColors.secondaryAccent,
      onSecondary: FixoraColors.textOnAccent,
      surface: FixoraColors.cardBackground,
      onSurface: FixoraColors.textPrimary,
      error: FixoraColors.error,
      onError: FixoraColors.textOnAccent,
      outline: FixoraColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FixoraColors.primaryBackground,
      canvasColor: FixoraColors.secondaryBackground,
      cardColor: FixoraColors.cardBackground,
      textTheme: FixoraTypography.textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: FixoraColors.primaryBackground,
        foregroundColor: FixoraColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: FixoraTypography.titleMedium.copyWith(
          letterSpacing: 0.3,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: FixoraColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FixoraColors.elevatedSurface,
        contentTextStyle: FixoraTypography.bodyMedium.copyWith(
          color: FixoraColors.textPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
          side: const BorderSide(color: FixoraColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: FixoraColors.secondaryBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
          side: const BorderSide(color: FixoraColors.border),
        ),
        titleTextStyle: FixoraTypography.titleLarge,
        contentTextStyle: FixoraTypography.bodyMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: FixoraColors.secondaryBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(FixoraSpacing.radiusXl),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return FixoraColors.textOnAccent;
          }
          return FixoraColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return FixoraColors.success;
          }
          return FixoraColors.elevatedSurface;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return FixoraColors.border;
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FixoraColors.inputSurface,
        hintStyle: FixoraTypography.bodyMedium.copyWith(
          color: FixoraColors.textMuted,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: FixoraSpacing.md,
          vertical: FixoraSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          borderSide: const BorderSide(color: FixoraColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          borderSide: const BorderSide(color: FixoraColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          borderSide: const BorderSide(
            color: FixoraColors.primaryAccent,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          borderSide: const BorderSide(color: FixoraColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          borderSide: const BorderSide(
            color: FixoraColors.error,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: FixoraColors.primaryAccent,
          foregroundColor: FixoraColors.textOnAccent,
          minimumSize: const Size(0, FixoraSpacing.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          ),
          textStyle: FixoraTypography.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FixoraColors.textPrimary,
          side: const BorderSide(color: FixoraColors.border),
          minimumSize: const Size(0, FixoraSpacing.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          ),
          textStyle: FixoraTypography.labelLarge,
        ),
      ),
    );
  }
}
