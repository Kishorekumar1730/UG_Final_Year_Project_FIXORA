import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

/// Semantic tone variants for [FixoraStatusBadge].
enum FixoraBadgeTone {
  accent,
  success,
  warning,
  error,
  neutral,
}

/// Compact pill status badge with semantic dot indicator.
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

  /// Builds a status badge tailored to [BookingStatus].
  factory FixoraStatusBadge.fromBookingStatus(
    BookingStatus status, {
    Key? key,
    bool compact = false,
  }) {
    switch (status) {
      case BookingStatus.findingProvider:
        return FixoraStatusBadge(
          key: key,
          label: 'Finding Provider',
          tone: FixoraBadgeTone.warning,
          compact: compact,
        );
      case BookingStatus.providerAssigned:
        return FixoraStatusBadge(
          key: key,
          label: 'En Route',
          tone: FixoraBadgeTone.accent,
          compact: compact,
        );
      case BookingStatus.arrived:
        return FixoraStatusBadge(
          key: key,
          label: 'Arrived',
          tone: FixoraBadgeTone.accent,
          compact: compact,
        );
      case BookingStatus.inProgress:
        return FixoraStatusBadge(
          key: key,
          label: 'In Progress',
          tone: FixoraBadgeTone.accent,
          compact: compact,
        );
      case BookingStatus.completed:
        return FixoraStatusBadge(
          key: key,
          label: 'Completed',
          tone: FixoraBadgeTone.success,
          compact: compact,
        );
      case BookingStatus.cancelled:
        return FixoraStatusBadge(
          key: key,
          label: 'Cancelled',
          tone: FixoraBadgeTone.error,
          compact: compact,
        );
    }
  }

  Color _toneColor() {
    switch (tone) {
      case FixoraBadgeTone.accent:
        return FixoraColors.primaryAccent;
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
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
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
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FixoraTypography.caption.copyWith(
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w600,
                color: color,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
