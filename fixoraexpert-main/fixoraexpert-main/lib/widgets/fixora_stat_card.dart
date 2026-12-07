import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import 'fixora_card.dart';

/// Analytical KPI card for Today's Overview and Earnings dashboards.
class FixoraStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final bool highlightBorder;
  final VoidCallback? onTap;

  const FixoraStatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    this.accentColor = FixoraColors.secondaryAccent,
    this.highlightBorder = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FixoraCard(
      onTap: onTap,
      padding: const EdgeInsets.all(FixoraSpacing.md),
      borderColor: highlightBorder
          ? accentColor.withValues(alpha: 0.45)
          : FixoraColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                ),
                child: Icon(icon, size: 18, color: accentColor),
              ),
              const Spacer(),
              if (onTap != null)
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: FixoraColors.textMuted,
                ),
            ],
          ),
          const SizedBox(height: FixoraSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: FixoraTypography.kpiValue.copyWith(
                color: highlightBorder
                    ? FixoraColors.primaryAccent
                    : FixoraColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FixoraTypography.bodySmall.copyWith(
              color: FixoraColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FixoraTypography.caption,
            ),
          ],
        ],
      ),
    );
  }
}
