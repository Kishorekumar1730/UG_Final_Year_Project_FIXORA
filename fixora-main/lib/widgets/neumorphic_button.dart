import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import 'fixora_buttons.dart';

/// Backward-compatible primary button wrapper mapped to [FixoraPrimaryButton].
class NeumorphicButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onPressed;
  final Color baseColor;
  final Color? glowColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const NeumorphicButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.baseColor = FixoraColors.primaryAccent,
    this.glowColor,
    this.borderRadius = FixoraSpacing.radiusMd,
    this.padding = const EdgeInsets.symmetric(
      horizontal: FixoraSpacing.lg,
      vertical: FixoraSpacing.sm,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final isDisabledSurface = baseColor == Colors.grey[850] ||
        baseColor == FixoraColors.elevatedSurface;

    if (isDisabledSurface) {
      return FixoraSecondaryButton(
        label: '',
        onPressed: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
      );
    }

    return FixoraPrimaryButton(
      onPressed: onPressed,
      padding: padding,
      borderRadius: BorderRadius.circular(borderRadius),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: FixoraColors.textOnAccent),
        child: child,
      ),
    );
  }
}
