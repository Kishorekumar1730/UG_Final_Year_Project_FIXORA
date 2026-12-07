import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

/// Official FIXORA brand emblem lockup aligned with the dark automotive-tech design system.
class FixoraBrandLogo extends StatelessWidget {
  final double size;
  final bool showGlow;
  final bool showWordmark;
  final bool showTagline;

  const FixoraBrandLogo({
    super.key,
    this.size = 110,
    this.showGlow = true,
    this.showWordmark = false,
    this.showTagline = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: FixoraColors.cardBackground,
            border: Border.all(
              color: showGlow
                  ? FixoraColors.primaryAccent.withValues(alpha: 0.35)
                  : FixoraColors.border,
              width: 1.2,
            ),
            boxShadow: showGlow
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
                : FixoraSpacing.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Image.asset(
              'assets/images/fixora_emblem.png',
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                Icons.build_circle_rounded,
                size: size * 0.52,
                color: FixoraColors.primaryAccent,
              ),
            ),
          ),
        ),
        if (showWordmark) ...[
          SizedBox(height: size * 0.16),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                FixoraColors.textPrimary,
                FixoraColors.accentLight,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: Text(
              'FIXORA',
              style: FixoraTypography.displayLarge.copyWith(
                fontSize: (size * 0.28).clamp(22, 38).toDouble(),
                fontWeight: FontWeight.w800,
                letterSpacing: 6,
                color: Colors.white,
              ),
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: FixoraSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: FixoraSpacing.sm,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: FixoraColors.elevatedSurface,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
                border: Border.all(color: FixoraColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    size: 13,
                    color: FixoraColors.primaryAccent,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'AI-POWERED HOME & AUTO CARE',
                    style: FixoraTypography.eyebrow.copyWith(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      color: FixoraColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
