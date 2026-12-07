import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../theme/fixora_colors.dart';

/// Backward-compatible color utility bridging legacy call sites to [FixoraColors].
class AppColors {
  static const Color background = FixoraColors.primaryBackground;
  static const Color surface = FixoraColors.secondaryBackground;
  static const Color card = FixoraColors.cardBackground;
  static const Color elevated = FixoraColors.elevatedSurface;

  // Unified Orange Accent Spectrum (replaces legacy silk-purple, neon cyan, and metallic gold)
  static const Color primaryAccent = FixoraColors.primaryAccent;
  static const Color deepSilkPurple = FixoraColors.secondaryBackground;
  static const Color royalPurple = FixoraColors.elevatedSurface;
  static const Color lightSilkPurple = FixoraColors.accentLight;
  static const Color goldSilkS = FixoraColors.primaryAccent;
  static const Color softGold = FixoraColors.accentLight;
  static const Color champagneGold = FixoraColors.accentLight;
  static const Color textWhite = FixoraColors.textPrimary;
  static const Color textGrey = FixoraColors.textSecondary;

  static const Color customerNeon = FixoraColors.primaryAccent;
  static const Color providerNeon = FixoraColors.primaryAccent;

  /// Returns the unified primary accent regardless of active role.
  static Color getRoleColor(UserRole role) {
    return FixoraColors.primaryAccent;
  }

  /// Returns a crisp dark surface color for both customer and provider contexts.
  static Color getCardSurface(UserRole role) {
    return FixoraColors.cardBackground;
  }
}
