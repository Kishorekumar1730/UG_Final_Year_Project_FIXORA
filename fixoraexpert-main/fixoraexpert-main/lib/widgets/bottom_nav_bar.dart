import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/constants/colors.dart';
import '../services/app_localization.dart';
import 'technician_bike_animation.dart';

class BottomNavBar extends StatefulWidget {
  final String?
      currentTab; // 'Home' | 'Requests' | 'Jobs' | 'Earnings' | 'Profile'
  final int? currentTabIndex; // 0 to 4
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

class _BottomNavBarState extends State<BottomNavBar>
    with TickerProviderStateMixin {
  late AnimationController _rideController;
  late Animation<double> _rideAnimation;
  late AnimationController _idleBobController;

  late int _currentIndex;
  int _fromIndex = 0;
  int _toIndex = 0;
  bool _isAnimating = false;
  bool _facingRight = true;

  static const double _bikeWidth = 36.0;
  static const double _bikeHeight = 26.0;

  static const List<Map<String, dynamic>> _tabs = [
    {'name': 'Home', 'icon': Icons.home_rounded, 'route': '/home'},
    {
      'name': 'Requests',
      'icon': Icons.description_rounded,
      'route': '/requests'
    },
    {'name': 'Jobs', 'icon': Icons.work_rounded, 'route': '/jobs'},
    {'name': 'Shop', 'icon': Icons.storefront_rounded, 'route': '/shop'},
    {'name': 'Profile', 'icon': Icons.person_rounded, 'route': '/profile'},
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = _getInitialIndex();
    _fromIndex = _currentIndex;
    _toIndex = _currentIndex;

    // Smooth riding motion ~520ms (with subtle acceleration/motion easing)
    _rideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    _rideAnimation = CurvedAnimation(
      parent: _rideController,
      curve: Curves.easeInOutCubic,
    );

    // Subtle gentle idle suspension bounce
    _idleBobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant BottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIdx = _getInitialIndex();
    if (newIdx != _currentIndex && !_isAnimating) {
      final facingRight = newIdx > _currentIndex;
      setState(() {
        _fromIndex = _currentIndex;
        _toIndex = newIdx;
        _facingRight = facingRight;
        _isAnimating = true;
      });
      _rideController.forward(from: 0.0).then((_) {
        if (!mounted) return;
        setState(() {
          _currentIndex = newIdx;
          _isAnimating = false;
        });
      });
    }
  }

  @override
  void dispose() {
    _rideController.dispose();
    _idleBobController.dispose();
    super.dispose();
  }

  int _getInitialIndex() {
    if (widget.currentTabIndex != null) {
      return widget.currentTabIndex!.clamp(0, 4);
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
    // 1. Disable repeated taps while animation is running
    if (_isAnimating) return;

    // 2. No animation when tapping the already-selected tab
    if (targetIndex == _currentIndex) return;

    final facingRight = targetIndex > _currentIndex;

    setState(() {
      _fromIndex = _currentIndex;
      _toIndex = targetIndex;
      _facingRight = facingRight;
      _isAnimating = true;
    });

    // 3-7. Animate bike smoothly toward the selected destination tab
    _rideController.forward(from: 0.0).then((_) {
      if (!mounted) return;
      setState(() {
        _currentIndex = targetIndex;
        _isAnimating = false;
      });

      // 8. After the bike animation finishes, open the selected page
      if (widget.onTabSelected != null) {
        widget.onTabSelected!(targetIndex);
      } else {
        final targetRoute = _tabs[targetIndex]['route'] as String;
        Navigator.of(context).pushReplacementNamed(targetRoute);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final tabWidth = totalWidth / 5.0;

        final startX = (_fromIndex + 0.5) * tabWidth - (_bikeWidth / 2.0);
        final targetX = (_toIndex + 0.5) * tabWidth - (_bikeWidth / 2.0);
        final idleX = (_currentIndex + 0.5) * tabWidth - (_bikeWidth / 2.0);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // ---------------------------------------------------------
            // 1. Apple iPhone Liquid Frosted Glass Capsule Dock
            // ---------------------------------------------------------
            ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    // Half & Half Mild Dual-Tone Glass Gradient: Frosted Teal (left) to Frosted Warm Copper (right)
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        colors.isDark
                            ? const Color(0xFF0D2D33).withOpacity(0.78)
                            : const Color(0xFFE2EFF2).withOpacity(0.85),
                        colors.isDark
                            ? const Color(0xFF281910).withOpacity(0.72)
                            : const Color(0xFFF7ECE3).withOpacity(0.85),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    // Specular glass bevel border with Apple-style refraction highlight
                    border: Border.all(
                      color: Colors.white
                          .withOpacity(colors.isDark ? 0.16 : 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withOpacity(colors.isDark ? 0.45 : 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: colors.copperGold.withOpacity(0.08),
                        blurRadius: 12,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: _tabs.asMap().entries.map((entry) {
                      final index = entry.key;
                      final tab = entry.value;
                      final isSelected =
                          (_isAnimating ? _toIndex : _currentIndex) == index;

                      return Expanded(
                        child: InkWell(
                          onTap: () => _onTabTapped(index),
                          borderRadius: BorderRadius.circular(16),
                          splashColor: colors.copperGold.withOpacity(0.2),
                          highlightColor: colors.copperGold.withOpacity(0.1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 6),
                            decoration: isSelected
                                ? BoxDecoration(
                                    // Apple Liquid Glass Active Pill
                                    gradient: LinearGradient(
                                      colors: [
                                        colors.secondaryTeal.withOpacity(
                                            colors.isDark ? 0.42 : 0.22),
                                        colors.copperGold.withOpacity(
                                            colors.isDark ? 0.28 : 0.20),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.28),
                                      width: 1.1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            colors.copperGold.withOpacity(0.18),
                                        blurRadius: 10,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  )
                                : null,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  tab['icon'] as IconData,
                                  size: 22,
                                  color: isSelected
                                      ? colors.copperGold
                                      : colors.textSecondary.withOpacity(0.85),
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    (tab['name'] as String).tr(context),
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? colors.copperGold
                                          : colors.textSecondary
                                              .withOpacity(0.85),
                                      letterSpacing: 0.2,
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
            ),

            // ---------------------------------------------------------
            // 2. Animated FIXORA Technician Motorcycle on the Nav Bar
            // ---------------------------------------------------------
            if (_isAnimating)
              AnimatedBuilder(
                animation: _rideAnimation,
                builder: (context, child) {
                  final t = _rideAnimation.value;
                  final currentX = startX + (targetX - startX) * t;

                  // Subtle riding suspension bounce
                  final rideBob = math.sin(t * math.pi * 6) * 1.4;

                  return Positioned(
                    top: -18.0 + rideBob,
                    left: currentX,
                    child: IgnorePointer(
                      child: TechnicianBikeWidget(
                        facingRight: _facingRight,
                        colors: colors,
                        animationProgress: t,
                        width: _bikeWidth,
                        height: _bikeHeight,
                      ),
                    ),
                  );
                },
              )
            else
              AnimatedBuilder(
                animation: _idleBobController,
                builder: (context, child) {
                  final idleBob =
                      math.sin(_idleBobController.value * math.pi) * 0.7;

                  return Positioned(
                    top: -18.0 + idleBob,
                    left: idleX,
                    child: IgnorePointer(
                      child: TechnicianBikeWidget(
                        facingRight: true,
                        colors: colors,
                        animationProgress: 0.0,
                        width: _bikeWidth,
                        height: _bikeHeight,
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}


