import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

class PrimaryButton extends StatefulWidget {
  final String title;
  final VoidCallback? onPress;
  final bool loading;
  final bool disabled;
  final Color? backgroundColor;
  final Color? textColor;
  final double? width;
  final double height;
  final Widget? icon;
  final bool isSecondary;

  const PrimaryButton({
    super.key,
    required this.title,
    this.onPress,
    this.loading = false,
    this.disabled = false,
    this.backgroundColor,
    this.textColor,
    this.width,
    this.height = FixoraSpacing.buttonHeight,
    this.icon,
    this.isSecondary = false,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  bool get _isInteractive => !widget.disabled && !widget.loading && widget.onPress != null;

  void _handleTap() {
    if (!_isInteractive) return;
    HapticFeedback.lightImpact();
    widget.onPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.textColor ??
        (widget.isSecondary ? FixoraColors.textPrimary : FixoraColors.textOnAccent);

    if (widget.isSecondary) {
      return GestureDetector(
        onTapDown: _isInteractive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _isInteractive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _handleTap,
        child: AnimatedScale(
          scale: _pressed ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Container(
            width: widget.width ?? double.infinity,
            height: widget.height,
            decoration: BoxDecoration(
              color: widget.backgroundColor ?? FixoraColors.elevatedSurface,
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
              border: Border.all(
                color: FixoraColors.border,
                width: 1.0,
              ),
            ),
            child: Center(child: _buildChild(fg)),
          ),
        ),
      );
    }

    // Primary Button matching FIXORA-main electric orange gradient & shadow
    return GestureDetector(
      onTapDown: _isInteractive ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _isInteractive ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: _isInteractive && widget.backgroundColor == null
                ? FixoraColors.accentGradient
                : null,
            color: !_isInteractive
                ? FixoraColors.elevatedSurface
                : widget.backgroundColor,
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
            border: _isInteractive
                ? null
                : Border.all(color: FixoraColors.border, width: 1),
            boxShadow: _isInteractive ? FixoraSpacing.primaryButtonShadow : null,
          ),
          child: Center(
            child: _buildChild(
              _isInteractive ? fg : FixoraColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChild(Color fg) {
    if (widget.loading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(fg),
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            widget.icon!,
            const SizedBox(width: FixoraSpacing.xs),
          ],
          Text(
            widget.title,
            maxLines: 1,
            style: FixoraTypography.labelLarge.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}
