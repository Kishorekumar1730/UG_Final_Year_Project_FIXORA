import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import 'fixora_card.dart';

/// Selectable 3D-asset service grid tile preserving authentic full-color artwork.
class FixoraServiceGridTile extends StatelessWidget {
  final String name;
  final String assetPath;
  final bool isSelected;
  final VoidCallback onTap;

  const FixoraServiceGridTile({
    super.key,
    required this.name,
    required this.assetPath,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FixoraCard(
      onTap: onTap,
      isSelected: isSelected,
      padding: const EdgeInsets.all(FixoraSpacing.sm),
      borderRadius: FixoraSpacing.radiusMd,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(FixoraSpacing.sm),
              decoration: BoxDecoration(
                color: isSelected
                    ? FixoraColors.primaryAccent.withValues(alpha: 0.12)
                    : FixoraColors.elevatedSurface,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                border: Border.all(
                  color: isSelected
                      ? FixoraColors.primaryAccent.withValues(alpha: 0.35)
                      : FixoraColors.borderSubtle,
                ),
              ),
              child: Image.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.build_circle_outlined,
                  color: isSelected
                      ? FixoraColors.primaryAccent
                      : FixoraColors.textSecondary,
                  size: 40,
                ),
              ),
            ),
          ),
          const SizedBox(height: FixoraSpacing.sm),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: FixoraTypography.labelMedium.copyWith(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? FixoraColors.textPrimary
                  : FixoraColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal category navigation card for Home discovery.
class FixoraCategoryRowCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String assetPath;
  final VoidCallback onTap;

  const FixoraCategoryRowCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.assetPath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FixoraCard(
      onTap: onTap,
      gradient: FixoraColors.cardGradient,
      padding: const EdgeInsets.symmetric(
        horizontal: FixoraSpacing.md,
        vertical: 6,
      ),
      borderRadius: FixoraSpacing.radiusLg,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(FixoraSpacing.xs),
            decoration: BoxDecoration(
              color: FixoraColors.elevatedSurface,
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
              border: Border.all(color: FixoraColors.borderSubtle),
            ),
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.home_repair_service_rounded,
                color: FixoraColors.primaryAccent,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: FixoraSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FixoraTypography.titleMedium.copyWith(fontSize: 17),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FixoraTypography.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: FixoraSpacing.xs),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: FixoraColors.accentSoftFill,
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
            ),
            child: const Icon(
              Icons.chevron_right_rounded,
              color: FixoraColors.primaryAccent,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
