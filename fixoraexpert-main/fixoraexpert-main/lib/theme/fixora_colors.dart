import 'package:flutter/material.dart';

/// FIXORA Expert Design System Color Tokens — White & Violet Edition.
///
/// Crisp off-white & pure white surfaces with Royal Violet (#6D28D9)
/// primary accents, Indigo (#4F46E5) secondary accents, and clean
/// semantic indicators matching the FIXORA Customer App.
abstract final class FixoraColors {
  // Official Light Surfaces
  static const Color primaryBackground = Color(0xFFF8F7FC);
  static const Color secondaryBackground = Color(0xFFFFFFFF);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color elevatedSurface = Color(0xFFF2EFFB);
  static const Color inputSurface = Color(0xFFFFFFFF);

  // Primary Violet Accent (FIXORA Brand & Primary CTAs)
  static const Color primaryAccent = Color(0xFF6D28D9);
  static const Color accentLight = Color(0xFF8B5CF6);
  static const Color accentDark = Color(0xFF5B21B6);
  static const Color accentSoftFill = Color(0x1A6D28D9);
  static const Color promoTintStart = Color(0xFFF3EFFE);
  static const Color promoTintEnd = Color(0xFFE7DFFE);

  // Secondary Indigo/Emerald Accent
  static const Color secondaryAccent = Color(0xFF4F46E5);
  static const Color secondarySoftFill = Color(0x1A4F46E5);

  // Typography
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnAccent = Color(0xFFFFFFFF);

  // Borders & Hairlines
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderSubtle = Color(0xFFEDE9FE);
  static const Color borderGlass = Color(0xFFDDD6FE);
  static const Color borderAccent = Color(0x806D28D9);

  // Semantic Colors
  static const Color success = Color(0xFF10B981);
  static const Color successSoftFill = Color(0x1A10B981);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoftFill = Color(0x1AD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoftFill = Color(0x1ADC2626);
  static const Color info = Color(0xFF4F46E5);

  // Controlled Surface & CTA Gradients
  static const LinearGradient accentGradient = LinearGradient(
    colors: [accentLight, primaryAccent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF5F3FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient promoCardGradient = LinearGradient(
    colors: [promoTintStart, promoTintEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const RadialGradient subtleAmbientRadial = RadialGradient(
    center: Alignment(0.0, -0.4),
    radius: 1.0,
    colors: [
      Color(0x187C3AED),
      Color(0x00F8F7FC),
    ],
  );
}
