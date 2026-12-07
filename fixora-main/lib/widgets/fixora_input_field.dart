import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

/// Unified dark input field supporting validation, prefix icons, and optional suffix widgets.
class FixoraInputField extends StatelessWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final bool enabled;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final AutovalidateMode? autovalidateMode;

  const FixoraInputField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.autovalidateMode,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: FixoraTypography.labelMedium.copyWith(
              color: FixoraColors.textSecondary,
            ),
          ),
          const SizedBox(height: FixoraSpacing.xs),
        ],
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          maxLines: maxLines,
          enabled: enabled,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          autovalidateMode: autovalidateMode,
          style: FixoraTypography.bodyLarge.copyWith(
            color: enabled
                ? FixoraColors.textPrimary
                : FixoraColors.textSecondary,
          ),
          cursorColor: FixoraColors.primaryAccent,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: prefixIcon != null && maxLines == 1
                ? Icon(
                    prefixIcon,
                    size: FixoraSpacing.iconMd,
                    color: FixoraColors.textSecondary,
                  )
                : null,
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}
