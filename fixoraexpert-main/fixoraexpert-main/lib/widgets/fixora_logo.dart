import 'package:flutter/material.dart';
import '../core/constants/colors.dart';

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
    final squircleRadius = borderRadius ?? (size * 0.16);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(squircleRadius),
        boxShadow: withGlow
            ? [
                BoxShadow(
                  color: AppColors.copperGold.withOpacity(0.3),
                  offset: const Offset(0, 4),
                  blurRadius: 14,
                ),
                BoxShadow(
                  color: AppColors.secondaryTeal.withOpacity(0.35),
                  offset: const Offset(0, 2),
                  blurRadius: 8,
                ),
              ]
            : null,
        border: withBorder
            ? Border.all(
                color: AppColors.copperGold,
                width: (size * 0.015).clamp(1.5, 3.5),
              )
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(squircleRadius),
        child: Image.asset(
          'assets/images/fixora-expert-logo.png',
          width: size,
          height: size,
          fit: fit,
        ),
      ),
    );
  }
}
