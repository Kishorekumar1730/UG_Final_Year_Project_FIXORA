import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';

/// Standard dark automotive-tech card surface matching FIXORA-main.
class FixoraCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool isSelected;
  final bool elevated;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final List<BoxShadow>? boxShadow;

  const FixoraCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.isSelected = false,
    this.elevated = false,
    this.gradient,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = FixoraSpacing.radiusLg,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorder = borderColor ??
        (isSelected ? FixoraColors.primaryAccent : FixoraColors.border);
    final effectiveColor = backgroundColor ??
        (isSelected
            ? FixoraColors.accentSoftFill
            : (elevated
                ? FixoraColors.elevatedSurface
                : FixoraColors.cardBackground));

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      margin: margin,
      padding: padding ?? const EdgeInsets.all(FixoraSpacing.md),
      decoration: BoxDecoration(
        color: gradient == null ? effectiveColor : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: effectiveBorder,
          width: isSelected ? 1.5 : 1.0,
        ),
        boxShadow: boxShadow ?? FixoraSpacing.cardShadow,
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: content,
      ),
    );
  }
}
