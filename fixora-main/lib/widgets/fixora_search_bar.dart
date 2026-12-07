import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

/// Refined glass-surface search input matching the FIXORA official design reference.
class FixoraSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onFilterTap;
  final Widget? trailing;

  const FixoraSearchBar({
    super.key,
    required this.controller,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onFilterTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.isNotEmpty;
        return Row(
          children: [
            Expanded(
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: FixoraColors.glassGradient,
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
                  border: Border.all(
                    color: hasText
                        ? FixoraColors.primaryOrange.withValues(alpha: 0.65)
                        : FixoraColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: FixoraSpacing.md),
                    const Icon(
                      Icons.search_rounded,
                      color: FixoraColors.textSecondary,
                      size: FixoraSpacing.iconMd,
                    ),
                    const SizedBox(width: FixoraSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        onChanged: onChanged,
                        onSubmitted: onSubmitted,
                        textInputAction: TextInputAction.search,
                        style: FixoraTypography.bodyLarge.copyWith(
                          color: FixoraColors.textPrimary,
                          fontSize: 14.5,
                        ),
                        cursorColor: FixoraColors.primaryOrange,
                        decoration: InputDecoration(
                          hintText: hintText,
                          hintStyle: FixoraTypography.bodyMedium.copyWith(
                            color: FixoraColors.textMuted,
                            fontSize: 13.5,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          fillColor: Colors.transparent,
                          filled: false,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 13),
                          isDense: true,
                        ),
                      ),
                    ),
                    if (hasText)
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: FixoraColors.textSecondary,
                          size: 18,
                        ),
                        tooltip: 'Clear search',
                        onPressed: () {
                          controller.clear();
                          onChanged?.call('');
                          onClear?.call();
                        },
                      ),
                    if (trailing != null) trailing!,
                  ],
                ),
              ),
            ),
            if (onFilterTap != null) ...[
              const SizedBox(width: FixoraSpacing.xs),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onFilterTap,
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: FixoraColors.glassGradient,
                      borderRadius:
                          BorderRadius.circular(FixoraSpacing.radiusMd),
                      border: Border.all(color: FixoraColors.border),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: FixoraColors.textSecondary,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
