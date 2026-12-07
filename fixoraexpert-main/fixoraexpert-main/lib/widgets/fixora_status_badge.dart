import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

enum FixoraBadgeTone {
  accent,
  secondary,
  success,
  warning,
  error,
  neutral,
}

/// Clean semantic status pill badge with subtle dot or icon indicator.
class FixoraStatusBadge extends StatelessWidget {
  final String label;
  final FixoraBadgeTone tone;
  final IconData? icon;
  final bool compact;

  const FixoraStatusBadge({
    super.key,
    required this.label,
    this.tone = FixoraBadgeTone.accent,
    this.icon,
    this.compact = false,
  });

  Color _toneColor() {
    switch (tone) {
      case FixoraBadgeTone.accent:
        return FixoraColors.primaryAccent;
      case FixoraBadgeTone.secondary:
        return FixoraColors.secondaryAccent;
      case FixoraBadgeTone.success:
        return FixoraColors.success;
      case FixoraBadgeTone.warning:
        return FixoraColors.warning;
      case FixoraBadgeTone.error:
        return FixoraColors.error;
      case FixoraBadgeTone.neutral:
        return FixoraColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _toneColor();
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? FixoraSpacing.xs : FixoraSpacing.sm,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 5),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FixoraTypography.caption.copyWith(
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
