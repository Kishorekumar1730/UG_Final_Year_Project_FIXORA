import 'package:flutter/material.dart';

/// Centralized color tokens for the official FIXORA White & Violet design system.
///
/// Royal Violet (#6D28D9) is reserved for primary CTAs, active navigation states,
/// key status highlights, and focused interactive indicators.
abstract final class FixoraColors {
  // Official Light Backgrounds & Surfaces
  static const Color primaryBackground = Color(0xFFF8F7FC);
  static const Color secondaryBackground = Color(0xFFFFFFFF);
  static const Color primarySurface = Color(0xFFFFFFFF);
  static const Color elevatedSurface = Color(0xFFF2EFFB);
  static const Color glassSurface = Color(0xFFF7F5FD);

  // Semantic Surface Aliases (for consistent component usage)
  static const Color cardBackground = primarySurface;
  static const Color inputSurface = secondaryBackground;

  // Primary Violet Accent Spectrum (aliases retained for backward compatibility)
  static const Color primaryViolet = Color(0xFF6D28D9);
  static const Color violetHighlight = Color(0xFF8B5CF6);
  static const Color primaryOrange = primaryViolet;
  static const Color orangeHighlight = violetHighlight;
  static const Color primaryAccent = primaryViolet;
  static const Color accentLight = violetHighlight;
  static const Color accentDark = Color(0xFF5B21B6);
  static const Color accentSoftFill = Color(0x1A6D28D9);
  static const Color promoTintStart = Color(0xFFF3EFFE);
  static const Color promoTintEnd = Color(0xFFE9E2FD);

  // Secondary & Semantic Colors
  static const Color secondaryBlue = Color(0xFF4F46E5);
  static const Color successGreen = Color(0xFF10B981);
  static const Color emergencyRed = Color(0xFFDC2626);

  static const Color success = successGreen;
  static const Color warning = Color(0xFFD97706);
  static const Color error = emergencyRed;
  static const Color info = secondaryBlue;

  // Typography (High-contrast slate on white/lavender surfaces)
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnAccent = Color(0xFFFFFFFF);

  // Borders & Hairlines
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderSubtle = Color(0xFFEDE9FE);
  static const Color borderGlass = Color(0xFFDDD6FE);
  static const Color borderAccent = Color(0x806D28D9);

  // Gradients
  static const LinearGradient accentGradient = LinearGradient(
    colors: [violetHighlight, primaryViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF5F3FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient glassGradient = LinearGradient(
    colors: [
      Color(0xF5FFFFFF),
      Color(0xEBF5F3FF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient promoCardGradient = LinearGradient(
    colors: [
      Color(0xFFF3EFFE),
      Color(0xFFE7DFFE),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroBackdropGradient = LinearGradient(
    colors: [
      Color(0xFFF3EFFE),
      Color(0xFFF8F7FC),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const RadialGradient subtleAmbientRadial = RadialGradient(
    center: Alignment(0.0, -0.35),
    radius: 1.0,
    colors: [
      Color(0x187C3AED),
      Color(0x00F8F7FC),
    ],
  );
}
