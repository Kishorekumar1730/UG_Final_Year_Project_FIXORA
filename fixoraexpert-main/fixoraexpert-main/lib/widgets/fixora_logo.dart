import 'package:flutter/material.dart';
import '../core/constants/colors.dart';

/// Official FIXORA EXPERT Brand Emblem Widget.
/// Renders the cohesive copper-gold & precision-teal geometric shield-wrench
/// emblem used across Onboarding, Auth, Home AppBar, and Operational screens.
class FixoraLogo extends StatelessWidget {
  final double size;
  final bool withGlow;
  final bool withBorder;
  final double? borderRadius;
  final BoxFit fit;

  const FixoraLogo({
    super.key,
    this.size = 110.0,
    this.withGlow = false,
    this.withBorder = false,
    this.borderRadius,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    final squircleRadius = borderRadius ?? (size * 0.24);
    final innerPadding = withBorder ? size * 0.14 : 0.0;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(innerPadding),
      decoration: BoxDecoration(
        gradient: withBorder
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0A2C31),
                  Color(0xFF052125),
                ],
              )
            : null,
        borderRadius: BorderRadius.circular(squircleRadius),
        boxShadow: withGlow
            ? [
                BoxShadow(
                  color: AppColors.copperGold.withValues(alpha: 0.34),
                  offset: const Offset(0, 4),
                  blurRadius: size * 0.26,
                ),
                BoxShadow(
                  color: const Color(0xFF14B8A6).withValues(alpha: 0.22),
                  offset: const Offset(0, 2),
                  blurRadius: size * 0.18,
                ),
              ]
            : null,
        border: withBorder
            ? Border.all(
                color: AppColors.copperGold.withValues(alpha: 0.85),
                width: (size * 0.02).clamp(1.2, 2.8),
              )
            : null,
      ),
      child: Image.asset(
        'assets/images/fixora_expert_emblem.png',
        fit: fit,
      ),
    );
  }
}
