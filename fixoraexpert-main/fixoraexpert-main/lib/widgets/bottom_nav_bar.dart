import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/app_localization.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';

class BottomNavBar extends StatefulWidget {
  final String? currentTab;
  final int? currentTabIndex;
  final ValueChanged<int>? onTabSelected;

  const BottomNavBar({
    super.key,
    this.currentTab,
    this.currentTabIndex,
    this.onTabSelected,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  late int _currentIndex;

  static const List<Map<String, dynamic>> _tabs = [
    {
      'name': 'Home',
      'icon': Icons.home_outlined,
      'activeIcon': Icons.home_rounded,
      'route': '/home',
    },
    {
      'name': 'Requests',
      'icon': Icons.description_outlined,
      'activeIcon': Icons.description_rounded,
      'route': '/requests',
    },
    {
      'name': 'Jobs',
      'icon': Icons.work_outline_rounded,
      'activeIcon': Icons.work_rounded,
      'route': '/jobs',
    },
    {
      'name': 'Profile',
      'icon': Icons.person_outline_rounded,
      'activeIcon': Icons.person_rounded,
      'route': '/profile',
    },
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = _getInitialIndex();
  }

  @override
  void didUpdateWidget(covariant BottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIdx = _getInitialIndex();
    if (newIdx != _currentIndex) {
      setState(() => _currentIndex = newIdx);
    }
  }

  int _getInitialIndex() {
    if (widget.currentTabIndex != null) {
      return widget.currentTabIndex!.clamp(0, _tabs.length - 1);
    }
    if (widget.currentTab != null) {
      return _getTabIndex(widget.currentTab!);
    }
    return 0;
  }

  int _getTabIndex(String tabName) {
    final idx = _tabs.indexWhere(
      (t) => (t['name'] as String).toLowerCase() == tabName.toLowerCase(),
    );
    return idx != -1 ? idx : 0;
  }

  void _onTabTapped(int targetIndex) {
    if (targetIndex == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = targetIndex);

    if (widget.onTabSelected != null) {
      widget.onTabSelected!(targetIndex);
    } else {
      final targetRoute = _tabs[targetIndex]['route'] as String;
      Navigator.of(context).pushReplacementNamed(targetRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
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
            border: Border.all(color: FixoraColors.borderGlass),
            boxShadow: FixoraSpacing.navShadow,
          ),
          child: Row(
            children: _tabs.asMap().entries.map((entry) {
              final index = entry.key;
              final tab = entry.value;
              final isSelected = _currentIndex == index;
              final itemColor = isSelected
                  ? FixoraColors.primaryAccent
                  : FixoraColors.textSecondary;

              return Expanded(
                child: GestureDetector(
                  onTap: () => _onTabTapped(index),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? RadialGradient(
                              center: const Alignment(0, -0.35),
                              radius: 0.95,
                              colors: [
                                FixoraColors.primaryAccent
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
                          isSelected
                              ? tab['activeIcon'] as IconData
                              : tab['icon'] as IconData,
                          size: 22,
                          color: itemColor,
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            (tab['name'] as String).tr(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.caption.copyWith(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: itemColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 2.5,
                          width: isSelected ? 22 : 0,
                          decoration: BoxDecoration(
                            color: FixoraColors.primaryAccent,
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
            }).toList(),
          ),
        ),
      ),
    );
  }
}
