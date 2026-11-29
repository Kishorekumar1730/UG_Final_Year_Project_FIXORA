import 'package:flutter/material.dart';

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

  static const AppThemeColors dark = AppThemeColors(
    isDark: true,
    background: Color(0xFF061719),
    deepBackground: Color(0xFF061719),
    cardBg: Color(0xFF102326),
    inputBg: Color(0xFF0D1E20),
    primaryDarkTeal: Color(0xFF003B40),
    secondaryTeal: Color(0xFF07545A),
    primaryTeal: Color(0xFF0A6E75),
    copperGold: Color(0xFFC77A3B),
    premiumGold: Color(0xFFF2B66D),
    lightCream: Color(0xFFFFF1DC),
    border: Color(0xFF28565A),
    borderDark: Color(0xFF1E464A),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFB8C5C5),
    white: Color(0xFFFFFFFF),
    success: Color(0xFF10B981),
    warning: Color(0xFFF59E0B),
    error: Color(0xFFEF4444),
    cardGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF102326), Color(0xFF091C1E)],
    ),
    primaryGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF07545A), Color(0xFFC77A3B)],
    ),
    headerGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF003B40), Color(0xFF061719)],
    ),
    copperGoldGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFC77A3B), Color(0xFFF2B66D)],
    ),
  );

  static const AppThemeColors light = AppThemeColors(
    isDark: false,
    background: Color(0xFFFFF8EF),
    deepBackground: Color(0xFFFFF8EF),
    cardBg: Color(0xFFFFFFFF),
    inputBg: Color(0xFFFFFFFF),
    primaryDarkTeal: Color(0xFF003B40),
    secondaryTeal: Color(0xFF07545A),
    primaryTeal: Color(0xFF07545A),
    copperGold: Color(0xFFC77A3B),
    premiumGold: Color(0xFFF2B66D),
    lightCream: Color(0xFFFFF1DC),
    border: Color(0xFFE6D5C2),
    borderDark: Color(0xFFDCC8B3),
    textPrimary: Color(0xFF172D2E),
    textSecondary: Color(0xFF667575),
    white: Color(0xFFFFFFFF),
    success: Color(0xFF10B981),
    warning: Color(0xFFF59E0B),
    error: Color(0xFFEF4444),
    cardGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xFFFAF5ED)],
    ),
    primaryGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF07545A), Color(0xFFC77A3B)],
    ),
    headerGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF07545A), Color(0xFF003B40)],
    ),
    copperGoldGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFC77A3B), Color(0xFFF2B66D)],
    ),
  );
}

class AppColors {
  /// Theme-adaptive color resolver.
  static AppThemeColors of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.dark
        ? AppThemeColors.dark
        : AppThemeColors.light;
  }

  // Brand static constants (used for default/fallback styling)
  static const Color background = Color(0xFF061719);
  static const Color deepBackground = Color(0xFF061719);
  static const Color cardBg = Color(0xFF102326);
  static const Color secondaryDark = Color(0xFF102326);
  static const Color inputBg = Color(0xFF0D1E20);
  static const Color primaryDarkTeal = Color(0xFF003B40);
  static const Color secondaryTeal = Color(0xFF07545A);
  static const Color primaryTeal = Color(0xFF0A6E75);
  static const Color primary = Color(0xFF07545A);
  static const Color primaryCyan = Color(0xFF0F8A94);
  static const Color brightCyan = Color(0xFF1AB3C0);
  static const Color deepBlue = Color(0xFF003B40);
  static const Color copperGold = Color(0xFFC77A3B);
  static const Color premiumGold = Color(0xFFF2B66D);
  static const Color primaryGold = Color(0xFFC77A3B);
  static const Color primaryOrange = Color(0xFFC77A3B);
  static const Color secondaryOrange = Color(0xFFF2B66D);
  static const Color lightCream = Color(0xFFFFF1DC);
  static const Color border = Color(0xFF28565A);
  static const Color borderDark = Color(0xFF1E464A);
  static const Color divider = Color(0xFF1E464A);
  static const Color copperBorder = Color(0xFFC77A3B);
  static const Color glow = Color(0x3307545A);
  static const Color goldGlow = Color(0x2EC77A3B);
  static const Color white = Color(0xFFFFFFFF);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB8C5C5);
  static const Color grey = Color(0xFFB8C5C5);
  static const Color silver = Color(0xFFD4DFDF);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF07545A), Color(0xFFC77A3B)],
  );

  static const LinearGradient copperGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC77A3B), Color(0xFFF2B66D)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF102326), Color(0xFF091C1E)],
  );

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF003B40), Color(0xFF061719)],
  );
}
