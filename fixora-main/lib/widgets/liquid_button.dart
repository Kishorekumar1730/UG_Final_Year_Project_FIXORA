import 'package:flutter/material.dart';
import '../theme/fixora_spacing.dart';
import 'fixora_buttons.dart';

/// Preserved symbol replacing slow 600ms rotation/blur flip with instant [FixoraPrimaryButton] feedback.
class LiquidButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onPressed;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color baseColor;
  final Color ambientColor;

  const LiquidButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.borderRadius = FixoraSpacing.radiusMd,
    this.padding = const EdgeInsets.symmetric(
      horizontal: FixoraSpacing.lg,
      vertical: FixoraSpacing.sm,
    ),
    this.baseColor = const Color(0xFFFF6B2C),
    this.ambientColor = const Color(0xFFFF8A3D),
  });

  @override
  Widget build(BuildContext context) {
    return FixoraPrimaryButton(
      onPressed: onPressed,
      padding: padding,
      borderRadius: BorderRadius.circular(borderRadius),
      child: child,
    );
  }
}
