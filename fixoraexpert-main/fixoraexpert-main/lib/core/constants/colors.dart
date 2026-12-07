import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';

// Alias for convenience
typedef ThemeColors = AppThemeColors;

class AppThemeColors {
  final bool isDark;
  final Color background;
  final Color deepBackground;
  final Color cardBg;
  final Color inputBg;
  final Color primaryDarkTeal;
  final Color secondaryTeal;
  final Color primaryTeal;
  final Color copperGold;
  final Color premiumGold;
  final Color lightCream;
  final Color border;
  final Color borderDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color white;
  final Color success;
  final Color warning;
  final Color error;
  final LinearGradient cardGradient;
  final LinearGradient primaryGradient;
  final LinearGradient headerGradient;
  final LinearGradient copperGoldGradient;

  const AppThemeColors({
    required this.isDark,
    required this.background,
    required this.deepBackground,
    required this.cardBg,
    required this.inputBg,
    required this.primaryDarkTeal,
    required this.secondaryTeal,
    required this.primaryTeal,
    required this.copperGold,
    required this.premiumGold,
    required this.lightCream,
    required this.border,
    required this.borderDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.white,
    required this.success,
    required this.warning,
    required this.error,
    required this.cardGradient,
    required this.primaryGradient,
    required this.headerGradient,
    required this.copperGoldGradient,
  });

  /// Aligned with FIXORA White & Violet Design System
  static const AppThemeColors dark = AppThemeColors(
    isDark: false,
    background: FixoraColors.primaryBackground,
    deepBackground: FixoraColors.primaryBackground,
    cardBg: FixoraColors.cardBackground,
    inputBg: FixoraColors.inputSurface,
    primaryDarkTeal: FixoraColors.secondaryBackground,
    secondaryTeal: FixoraColors.elevatedSurface,
    primaryTeal: FixoraColors.primaryAccent,
    copperGold: FixoraColors.primaryAccent,
    premiumGold: FixoraColors.accentLight,
    lightCream: FixoraColors.textPrimary,
    border: FixoraColors.border,
    borderDark: FixoraColors.borderSubtle,
    textPrimary: FixoraColors.textPrimary,
    textSecondary: FixoraColors.textSecondary,
    white: FixoraColors.textOnAccent,
    success: FixoraColors.success,
    warning: FixoraColors.warning,
    error: FixoraColors.error,
    cardGradient: FixoraColors.cardGradient,
    primaryGradient: FixoraColors.accentGradient,
    headerGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        FixoraColors.secondaryBackground,
        FixoraColors.primaryBackground,
      ],
    ),
    copperGoldGradient: FixoraColors.accentGradient,
  );

  static const AppThemeColors light = AppThemeColors(
    isDark: false,
    background: Color(0xFFF6F7F9),
    deepBackground: Color(0xFFF6F7F9),
    cardBg: Color(0xFFFFFFFF),
    inputBg: Color(0xFFFFFFFF),
    primaryDarkTeal: FixoraColors.secondaryBackground,
    secondaryTeal: FixoraColors.primaryAccent,
    primaryTeal: FixoraColors.primaryAccent,
    copperGold: FixoraColors.primaryAccent,
    premiumGold: FixoraColors.accentLight,
    lightCream: FixoraColors.textPrimary,
    border: Color(0xFFE2E5EA),
    borderDark: Color(0xFFD0D5DD),
    textPrimary: Color(0xFF101214),
    textSecondary: Color(0xFF5A626A),
    white: Color(0xFFFFFFFF),
    success: FixoraColors.success,
    warning: FixoraColors.warning,
    error: FixoraColors.error,
    cardGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xFFF6F7F9)],
    ),
    primaryGradient: FixoraColors.accentGradient,
    headerGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [FixoraColors.secondaryBackground, FixoraColors.primaryBackground],
    ),
    copperGoldGradient: FixoraColors.accentGradient,
  );
}

class AppColors {
  /// Theme-adaptive color resolver (FIXORA-main Dark Automotive-Tech primary).
  static AppThemeColors of(BuildContext context) {
    return AppThemeColors.dark;
  }

  // Brand static constants unified with FixoraColors
  static const Color background = FixoraColors.primaryBackground;
  static const Color deepBackground = FixoraColors.primaryBackground;
  static const Color cardBg = FixoraColors.cardBackground;
  static const Color secondaryDark = FixoraColors.secondaryBackground;
  static const Color inputBg = FixoraColors.inputSurface;
  static const Color primaryDarkTeal = FixoraColors.secondaryBackground;
  static const Color secondaryTeal = FixoraColors.elevatedSurface;
  static const Color primaryTeal = FixoraColors.primaryAccent;
  static const Color primary = FixoraColors.primaryAccent;
  static const Color primaryCyan = FixoraColors.accentLight;
  static const Color brightCyan = FixoraColors.accentLight;
  static const Color deepBlue = FixoraColors.secondaryBackground;
  static const Color copperGold = FixoraColors.primaryAccent;
  static const Color premiumGold = FixoraColors.accentLight;
  static const Color primaryGold = FixoraColors.primaryAccent;
  static const Color primaryOrange = FixoraColors.primaryAccent;
  static const Color secondaryOrange = FixoraColors.accentLight;
  static const Color lightCream = FixoraColors.textPrimary;
  static const Color border = FixoraColors.border;
  static const Color borderDark = FixoraColors.borderSubtle;
  static const Color divider = FixoraColors.borderSubtle;
  static const Color copperBorder = FixoraColors.borderAccent;
  static const Color glow = FixoraColors.accentSoftFill;
  static const Color goldGlow = FixoraColors.accentSoftFill;
  static const Color white = FixoraColors.textOnAccent;
  static const Color primaryText = FixoraColors.textPrimary;
  static const Color textPrimary = FixoraColors.textPrimary;
  static const Color textSecondary = FixoraColors.textSecondary;
  static const Color grey = FixoraColors.textSecondary;
  static const Color silver = FixoraColors.textSecondary;
  static const Color success = FixoraColors.success;
  static const Color warning = FixoraColors.warning;
  static const Color error = FixoraColors.error;

  static const LinearGradient primaryGradient = FixoraColors.accentGradient;
  static const LinearGradient copperGradient = FixoraColors.accentGradient;
  static const LinearGradient cardGradient = FixoraColors.cardGradient;

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [FixoraColors.secondaryBackground, FixoraColors.primaryBackground],
  );
}
