import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

/// Descriptor for a destination inside [FixoraBottomNav].
class FixoraNavItemData {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const FixoraNavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

/// Fixed glass-elevated bottom navigation bar matching the official FIXORA design reference.
class FixoraBottomNav extends StatelessWidget {
  final List<FixoraNavItemData> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const FixoraBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final horizontalMargin = MediaQuery.sizeOf(context).width < 360
        ? FixoraSpacing.sm
        : FixoraSpacing.md;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalMargin,
          FixoraSpacing.xxs,
          horizontalMargin,
          FixoraSpacing.xs,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusXl),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: FixoraSpacing.xs,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.94),
                    FixoraColors.elevatedSurface.withValues(alpha: 0.96),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusXl),
                border: Border.all(
                  color: FixoraColors.borderGlass,
                ),
                boxShadow: FixoraSpacing.navShadow,
              ),
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = index == currentIndex;
                  final color = isSelected
                      ? FixoraColors.primaryOrange
                      : FixoraColors.textSecondary;

                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (index != currentIndex) {
                          HapticFeedback.selectionClick();
                        }
                        onTap(index);
                      },
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? RadialGradient(
                                  center: const Alignment(0, -0.35),
                                  radius: 0.95,
                                  colors: [
                                    FixoraColors.primaryViolet
                                        .withValues(alpha: 0.14),
                                    Colors.transparent,
                                  ],
                                )
                              : null,
                          borderRadius:
                              BorderRadius.circular(FixoraSpacing.radiusLg),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              color: color,
                              size: 22,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FixoraTypography.caption.copyWith(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: color,
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 2.5,
                              width: isSelected ? 22 : 0,
                              decoration: BoxDecoration(
                                color: FixoraColors.primaryOrange,
                                borderRadius: BorderRadius.circular(
                                  FixoraSpacing.radiusPill,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
