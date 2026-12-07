import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

/// Consistent section header with optional eyebrow, badge pill, or trailing action.
class FixoraSectionHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? badgeLabel;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const FixoraSectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.badgeLabel,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: FixoraTypography.eyebrow,
                ),
                const SizedBox(height: FixoraSpacing.xxs),
              ],
              Text(
                title,
                style: FixoraTypography.headlineMedium.copyWith(fontSize: 19),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (badgeLabel != null)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: FixoraSpacing.sm,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: FixoraColors.accentSoftFill,
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
              border: Border.all(
                color: FixoraColors.primaryAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              badgeLabel!.toUpperCase(),
              style: FixoraTypography.eyebrow.copyWith(
                fontSize: 10,
                letterSpacing: 1.0,
              ),
            ),
          )
        else if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              foregroundColor: FixoraColors.primaryAccent,
              padding: const EdgeInsets.symmetric(
                horizontal: FixoraSpacing.xs,
                vertical: FixoraSpacing.xxs,
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: FixoraTypography.labelMedium.copyWith(
                color: FixoraColors.primaryAccent,
              ),
            ),
          ),
      ],
    );
  }
}
