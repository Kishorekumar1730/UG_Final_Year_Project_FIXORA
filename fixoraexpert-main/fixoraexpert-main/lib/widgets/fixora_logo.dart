import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';

/// Official FIXORA EXPERT Brand Emblem Widget.
/// Aligned with FIXORA-main Dark Automotive-Tech emblem lockup.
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
        color: withBorder ? FixoraColors.cardBackground : null,
        borderRadius: BorderRadius.circular(squircleRadius),
        boxShadow: withGlow
            ? [
                BoxShadow(
                  color: FixoraColors.primaryAccent.withValues(alpha: 0.22),
                  blurRadius: 28,
                  spreadRadius: 1,
                ),
                const BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ]
            : (withBorder ? FixoraSpacing.cardShadow : null),
        border: withBorder
            ? Border.all(
                color: withGlow
                    ? FixoraColors.primaryAccent.withValues(alpha: 0.35)
                    : FixoraColors.border,
                width: 1.2,
              )
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(squircleRadius),
        child: Image.asset(
          'assets/images/fixora_expert_emblem.png',
          fit: fit,
          errorBuilder: (_, __, ___) => Icon(
            Icons.build_circle_rounded,
            size: size * 0.52,
            color: FixoraColors.primaryAccent,
          ),
        ),
      ),
    );
  }
}
