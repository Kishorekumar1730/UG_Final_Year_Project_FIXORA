import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import 'fixora_card.dart';

/// Restrained skeleton loading placeholder preserving layout stability.
class FixoraSkeletonCard extends StatefulWidget {
  final double height;
  final EdgeInsetsGeometry? margin;

  const FixoraSkeletonCard({
    super.key,
    this.height = 110,
    this.margin,
  });

  @override
  State<FixoraSkeletonCard> createState() => _FixoraSkeletonCardState();
}

class _FixoraSkeletonCardState extends State<FixoraSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        height: widget.height,
        margin: widget.margin,
        padding: const EdgeInsets.all(FixoraSpacing.md),
        decoration: BoxDecoration(
          color: FixoraColors.cardBackground,
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
          border: Border.all(color: FixoraColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 120,
              height: 14,
              decoration: BoxDecoration(
                color: FixoraColors.elevatedSurface,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: FixoraSpacing.sm),
            Container(
              width: double.infinity,
              height: 12,
              decoration: BoxDecoration(
                color: FixoraColors.elevatedSurface,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const Spacer(),
            Container(
              width: 180,
              height: 12,
              decoration: BoxDecoration(
                color: FixoraColors.elevatedSurface,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Consistent empty state card with icon, message, and optional action button.
class FixoraEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const FixoraEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return FixoraCard(
      padding: const EdgeInsets.symmetric(
        horizontal: FixoraSpacing.xl,
        vertical: FixoraSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: FixoraColors.elevatedSurface,
              shape: BoxShape.circle,
              border: Border.all(color: FixoraColors.border),
            ),
            child: Icon(icon, size: 26, color: FixoraColors.textSecondary),
          ),
          const SizedBox(height: FixoraSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: FixoraTypography.titleLarge,
          ),
          const SizedBox(height: FixoraSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: FixoraTypography.bodyMedium,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: FixoraSpacing.lg),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(140, FixoraSpacing.compactButtonHeight),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Consistent error state card with retry CTA.
class FixoraErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const FixoraErrorState({
    super.key,
    this.title = 'Unable to load data',
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return FixoraCard(
      borderColor: FixoraColors.error.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(FixoraSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: FixoraColors.errorSoftFill,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: FixoraColors.error,
              size: 24,
            ),
          ),
          const SizedBox(height: FixoraSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: FixoraTypography.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: FixoraTypography.bodyMedium,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: FixoraSpacing.md),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(130, FixoraSpacing.compactButtonHeight),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
