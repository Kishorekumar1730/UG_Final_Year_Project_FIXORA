import 'package:flutter/material.dart';
import '../core/constants/colors.dart';

class PrimaryButton extends StatelessWidget {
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
    this.height = 52.0,
    this.icon,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final isInteractive = !disabled && !loading && onPress != null;
    final fg =
        textColor ?? (isSecondary ? AppColors.premiumGold : AppColors.white);

    if (isSecondary) {
      return Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.primaryDarkTeal,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: AppColors.copperGold.withOpacity(0.85), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.copperGold.withOpacity(0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isInteractive ? onPress : null,
            borderRadius: BorderRadius.circular(14),
            child: Center(
              child: _buildChild(fg),
            ),
          ),
        ),
      );
    }

    // Primary Button with Teal-to-Copper-Gold gradient
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        gradient: isInteractive
            ? (backgroundColor != null
                ? null
                : const LinearGradient(
                    colors: [AppColors.secondaryTeal, AppColors.copperGold],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ))
            : null,
        color: !isInteractive
            ? AppColors.primaryDarkTeal.withOpacity(0.4)
            : (backgroundColor ?? AppColors.secondaryTeal),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isInteractive
              ? AppColors.copperGold.withOpacity(0.6)
              : AppColors.borderDark,
          width: 1.2,
        ),
        boxShadow: isInteractive
            ? [
                BoxShadow(
                  color: AppColors.copperGold.withOpacity(0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: AppColors.secondaryTeal.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isInteractive ? onPress : null,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: _buildChild(isInteractive ? fg : fg.withOpacity(0.5)),
          ),
        ),
      ),
    );
  }

  Widget _buildChild(Color fg) {
    if (loading) {
      return SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(fg),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          icon!,
          const SizedBox(width: 8),
        ],
        Text(
          title,
          style: TextStyle(
            color: fg,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}
