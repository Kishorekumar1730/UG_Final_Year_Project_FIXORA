import 'package:flutter/material.dart';
import 'fixora_colors.dart';

/// Consistent spacing, sizing, border radius, and elevation scale for FIXORA Expert.
/// Scale: 4, 8, 12, 16, 20, 24, 32 px.
abstract final class FixoraSpacing {
  // Spacing Scale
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
  static const double radiusLg = 16.0;
  static const double radiusXl = 20.0;
  static const double radiusPill = 28.0;

  // Component Dimensions
  static const double buttonHeight = 52.0;
  static const double compactButtonHeight = 42.0;
  static const double inputHeight = 52.0;
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;

  // Clean, Restrained Elevation Shadows for Light UI
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F1E1038),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> navShadow = [
    BoxShadow(
      color: Color(0x181E1038),
      blurRadius: 22,
      offset: Offset(0, 8),
    ),
  ];

  static List<BoxShadow> primaryButtonShadow = [
    BoxShadow(
      color: FixoraColors.primaryAccent.withValues(alpha: 0.22),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
}
