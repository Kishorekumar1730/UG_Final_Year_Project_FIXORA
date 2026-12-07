import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import 'fixora_buttons.dart';

/// Unified top navigation bar with rounded dark back control.
class FixoraAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final bool showBackButton;
  final List<Widget>? actions;
  final Color? backgroundColor;

  const FixoraAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.showBackButton = true,
    this.actions,
    this.backgroundColor,
  });

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor ?? FixoraColors.primaryBackground,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: FixoraSpacing.horizontalPadding(context),
            vertical: FixoraSpacing.xs,
          ),
          child: Row(
            children: [
              if (showBackButton && Navigator.of(context).canPop())
                FixoraIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  size: 40,
                  iconSize: 18,
                  tooltip: 'Back',
                  onPressed: onBack ?? () => Navigator.of(context).pop(),
                )
              else
                const SizedBox(width: 40),
              const SizedBox(width: FixoraSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FixoraTypography.titleMedium.copyWith(
                        letterSpacing: 0.4,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FixoraTypography.caption,
                      ),
                  ],
                ),
              ),
              if (actions != null && actions!.isNotEmpty)
                Row(mainAxisSize: MainAxisSize.min, children: actions!)
              else
                const SizedBox(width: 40),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editorial header block used above forms, service grids, and booking steps.
class FixoraPageHeader extends StatelessWidget {
  final String? eyebrow;
  final String title;
  final String? subtitle;

  const FixoraPageHeader({
    super.key,
    this.eyebrow,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (eyebrow != null) ...[
          Text(eyebrow!.toUpperCase(), style: FixoraTypography.eyebrow),
          const SizedBox(height: FixoraSpacing.xs),
        ],
        Text(title, style: FixoraTypography.headlineLarge),
        if (subtitle != null) ...[
          const SizedBox(height: FixoraSpacing.xs),
          Text(subtitle!, style: FixoraTypography.bodyMedium),
        ],
      ],
    );
  }
}

/// Centered empty state panel with restrained icon badge and optional action.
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
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(FixoraSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: FixoraColors.elevatedSurface,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
                border: Border.all(color: FixoraColors.border),
              ),
              child: Icon(
                icon,
                color: FixoraColors.textMuted,
                size: 32,
              ),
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
              SizedBox(
                width: 220,
                child: FixoraPrimaryButton(
                  label: actionLabel,
                  onPressed: onAction,
                  height: FixoraSpacing.compactButtonHeight,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Standardized orange loading spinner with optional status caption.
class FixoraLoadingIndicator extends StatelessWidget {
  final String? message;

  const FixoraLoadingIndicator({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              color: FixoraColors.primaryOrange,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: FixoraSpacing.sm),
            Text(message!, style: FixoraTypography.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Standardized error state panel with retry action.
class FixoraErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  const FixoraErrorState({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try Again',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(FixoraSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: FixoraColors.emergencyRed.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
                border: Border.all(
                  color: FixoraColors.emergencyRed.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                color: FixoraColors.emergencyRed,
                size: 30,
              ),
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
            if (onRetry != null) ...[
              const SizedBox(height: FixoraSpacing.lg),
              SizedBox(
                width: 200,
                child: FixoraPrimaryButton(
                  label: retryLabel,
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                  height: FixoraSpacing.compactButtonHeight,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Subtle animated skeleton placeholder for loading cards and lists.
class FixoraSkeletonBox extends StatefulWidget {
  final double height;
  final double? width;
  final double borderRadius;

  const FixoraSkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = FixoraSpacing.radiusMd,
  });

  @override
  State<FixoraSkeletonBox> createState() => _FixoraSkeletonBoxState();
}

class _FixoraSkeletonBoxState extends State<FixoraSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          FixoraColors.primarySurface,
          FixoraColors.elevatedSurface,
          _controller.value,
        )!;
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: FixoraColors.borderSubtle),
          ),
        );
      },
    );
  }
}
