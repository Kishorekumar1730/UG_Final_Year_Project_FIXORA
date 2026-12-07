import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

/// Primary gradient action button for the FIXORA design system.
class FixoraPrimaryButton extends StatefulWidget {
  final String? label;
  final Widget? child;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double height;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;

  const FixoraPrimaryButton({
    super.key,
    this.label,
    this.child,
    this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.height = FixoraSpacing.buttonHeight,
    this.padding,
    this.borderRadius,
  }) : assert(label != null || child != null, 'Provide either label or child');

  @override
  State<FixoraPrimaryButton> createState() => _FixoraPrimaryButtonState();
}

class _FixoraPrimaryButtonState extends State<FixoraPrimaryButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  void _handleTap() {
    if (!_enabled) return;
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final radius =
        widget.borderRadius ?? BorderRadius.circular(FixoraSpacing.radiusMd);

    return GestureDetector(
      onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: widget.height,
          padding: widget.padding ??
              const EdgeInsets.symmetric(horizontal: FixoraSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: _enabled ? FixoraColors.accentGradient : null,
            color: _enabled ? null : FixoraColors.elevatedSurface,
            border: _enabled
                ? null
                : Border.all(color: FixoraColors.border, width: 1),
            boxShadow: _enabled ? FixoraSpacing.primaryButtonShadow : null,
          ),
          child: Center(
            child: widget.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: FixoraColors.textOnAccent,
                    ),
                  )
                : widget.child ??
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(
                              widget.icon,
                              size: FixoraSpacing.iconMd,
                              color: _enabled
                                  ? FixoraColors.textOnAccent
                                  : FixoraColors.textMuted,
                            ),
                            const SizedBox(width: FixoraSpacing.xs),
                          ],
                          Text(
                            widget.label!,
                            maxLines: 1,
                            style: FixoraTypography.labelLarge.copyWith(
                              color: _enabled
                                  ? FixoraColors.textOnAccent
                                  : FixoraColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
          ),
        ),
      ),
    );
  }
}

/// Secondary dark surface button with crisp hairline border.
class FixoraSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? accentColor;
  final double height;
  final EdgeInsetsGeometry? padding;
  final bool isLoading;

  const FixoraSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.accentColor,
    this.height = FixoraSpacing.buttonHeight,
    this.padding,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = accentColor ?? FixoraColors.textPrimary;
    final borderColor = accentColor != null
        ? accentColor!.withValues(alpha: 0.45)
        : FixoraColors.border;

    return Material(
      color: accentColor != null
          ? accentColor!.withValues(alpha: 0.08)
          : FixoraColors.elevatedSurface,
      borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
      child: InkWell(
        onTap: isLoading
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed?.call();
              },
        borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
        child: Container(
          height: height,
          padding: padding ??
              const EdgeInsets.symmetric(horizontal: FixoraSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fg,
                    ),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: FixoraSpacing.iconMd, color: fg),
                          const SizedBox(width: FixoraSpacing.xs),
                        ],
                        Text(
                          label,
                          maxLines: 1,
                          style: FixoraTypography.labelLarge.copyWith(color: fg),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Compact square or circular icon button with consistent dark surface treatment.
class FixoraIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? iconColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final double size;
  final double iconSize;
  final bool isCircular;
  final String? tooltip;

  const FixoraIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.iconColor,
    this.backgroundColor,
    this.borderColor,
    this.size = 44,
    this.iconSize = FixoraSpacing.iconMd,
    this.isCircular = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final radius = isCircular
        ? BorderRadius.circular(size / 2)
        : BorderRadius.circular(FixoraSpacing.radiusSm);

    final button = Material(
      color: backgroundColor ?? FixoraColors.elevatedSurface,
      borderRadius: radius,
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: borderColor ?? FixoraColors.border,
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            color: iconColor ?? FixoraColors.textPrimary,
            size: iconSize,
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
