import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import 'fixora_buttons.dart';

/// Helper for presenting cohesive dark automotive-tech bottom sheets.
abstract final class FixoraBottomSheet {
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isScrollControlled = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: FixoraColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(FixoraSpacing.radiusXl),
        ),
        side: BorderSide(color: FixoraColors.border),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: FixoraSpacing.sm),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: FixoraColors.border,
                    borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
                  ),
                ),
                const SizedBox(height: FixoraSpacing.sm),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Helper for standardized FIXORA confirmation and informational dialogs.
abstract final class FixoraDialog {
  static Future<bool?> showConfirm({
    required BuildContext context,
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    IconData icon = Icons.info_outline_rounded,
    Color? accentColor,
    bool isDestructive = false,
  }) {
    final tone = accentColor ??
        (isDestructive ? FixoraColors.error : FixoraColors.primaryAccent);

    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FixoraColors.secondaryBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
          side: const BorderSide(color: FixoraColors.border),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(FixoraSpacing.xs),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
              ),
              child: Icon(icon, color: tone, size: FixoraSpacing.iconMd),
            ),
            const SizedBox(width: FixoraSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: FixoraTypography.titleLarge,
              ),
            ),
          ],
        ),
        content: Text(message, style: FixoraTypography.bodyMedium),
        actions: [
          Row(
            children: [
              Expanded(
                child: FixoraSecondaryButton(
                  label: cancelLabel,
                  height: FixoraSpacing.compactButtonHeight,
                  onPressed: () => Navigator.of(ctx).pop(false),
                ),
              ),
              const SizedBox(width: FixoraSpacing.sm),
              Expanded(
                child: isDestructive
                    ? FixoraSecondaryButton(
                        label: confirmLabel,
                        accentColor: FixoraColors.error,
                        height: FixoraSpacing.compactButtonHeight,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      )
                    : FixoraPrimaryButton(
                        label: confirmLabel,
                        height: FixoraSpacing.compactButtonHeight,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
