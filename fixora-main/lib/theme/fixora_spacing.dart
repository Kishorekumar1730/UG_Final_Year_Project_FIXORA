import 'package:flutter/material.dart';
import 'fixora_colors.dart';

/// Shared spacing, sizing, border radius, and elevation constants.
abstract final class FixoraSpacing {
  // 4-point Spacing Scale
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 40.0;

  // Responsive horizontal screen padding
  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 360) return 16.0;
    if (width >= 600) return 28.0;
    return 20.0;
  }

  // Border Radii
  static const double radiusXs = 8.0;
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;
  static const double radiusXl = 24.0;
  static const double radiusPill = 32.0;

  // Component Dimensions
  static const double buttonHeight = 54.0;
  static const double compactButtonHeight = 44.0;
  static const double inputHeight = 52.0;
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;

  // Controlled Elevation Shadows (clean soft ambient light shadows)
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F1E1038),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> navShadow = [
    BoxShadow(
      color: Color(0x181E1038),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  static List<BoxShadow> primaryButtonShadow = [
    BoxShadow(
      color: FixoraColors.primaryAccent.withValues(alpha: 0.24),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}
