import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/technician_avatar.dart';
import '../../models/technician_model.dart';
import '../../models/job_request_model.dart';
import '../../services/technician_service.dart';
import '../../services/job_service.dart';
import '../../services/auth_service.dart';
import '../../services/app_localization.dart';
import '../../widgets/mini_radar_map.dart';
import '../earnings/earnings_screen.dart';
import '../main_shell/main_shell_screen.dart';

/// FIXORA Expert Home Screen — Polished & High-Depth Mobile Technician Dashboard.
/// Preserves the exact original layout and information hierarchy while providing
/// rich visual depth, glassmorphic card layering, and refined micro-interactions.
class ExpertHomeScreen extends StatefulWidget {
  final bool showBottomNav;
  const ExpertHomeScreen({super.key, this.showBottomNav = true});

  @override
  State<ExpertHomeScreen> createState() => _ExpertHomeScreenState();
}

class _ExpertHomeScreenState extends State<ExpertHomeScreen>
    with SingleTickerProviderStateMixin {
  TechnicianModel? _technician;
  List<JobRequestModel> _nearbyRequests = [];
  Map<String, dynamic> _stats = {
    'todayJobs': 0,
    'pendingJobs': 0,
    'completedJobs': 0,
    'todayEarnings': 0,
  };
  bool _isLoading = false;
  StreamSubscription<List<JobRequestModel>>? _streamSubscription;

  // Filter option: Specialization only or All nearby
  bool _filterBySpecialization = false;
  int _selectedRadiusKm = 5; // Default: 5 km first, then 10 km

  List<JobRequestModel> get _radiusFilteredRequests {
    final tech = _technician;
    final tLat = tech?.latitude ?? 13.0827;
    final tLon = tech?.longitude ?? 80.2107;
    return _nearbyRequests.where((r) {
      double d = r.distanceKm;
      if (d <= 0) {
        const p = 0.017453292519943295;
        final a = 0.5 -
            math.cos((r.customerLatitude - tLat) * p) / 2 +
            math.cos(tLat * p) *
                math.cos(r.customerLatitude * p) *
                (1 - math.cos((r.customerLongitude - tLon) * p)) /
                2;
        d = (12742 * math.asin(math.sqrt(a))).toDouble();
      }
      return d <= _selectedRadiusKm.toDouble() + 0.2;
    }).toList();
  }

  // Permission simulation state
  bool _hasLocationPermission = true;
  bool _isGpsEnabled = true;

  // Subtle pulse controller for online beacon and notifications
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _technician = TechnicianService.currentSessionSync;
    _isLoading = _technician == null;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _loadFast();
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadFast() async {
    final isValid = await AuthService.isSessionValid();
    if (!isValid) {
      if (mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/login', (route) => false);
      }
      return;
    }

    final tech = await TechnicianService.getCurrentSession();
    if (tech == null) {
      if (mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/login', (route) => false);
      }
      return;
    }

    final stats = await JobService.getDashboardOverviewStats();

    final nearby = await JobService.getNearbyRequestsForTechnician(
      tech,
      filterBySpecialization: _filterBySpecialization,
    );

    _streamSubscription?.cancel();
    _streamSubscription = JobService.streamNearbyRequestsForTechnician(
      tech,
      filterBySpecialization: _filterBySpecialization,
    ).listen((liveReqs) {
      if (!mounted) return;
      setState(() {
        _nearbyRequests = liveReqs;
      });
    }, onError: (e) {
      debugPrint('[HomeScreen] Live requests stream note: $e');
    });

    if (!mounted) return;
    setState(() {
      _technician = tech;
      _nearbyRequests = nearby;
      _stats = stats;
      _isLoading = false;
    });
  }

  Future<void> _loadAll() async {
    final tech = await TechnicianService.getCurrentSession(forceRemote: true);
    final stats =
        await JobService.getDashboardOverviewStats(forceRefresh: true);

    List<JobRequestModel> nearby = [];
    if (tech != null) {
      nearby = await JobService.getNearbyRequestsForTechnician(
        tech,
        filterBySpecialization: _filterBySpecialization,
        forceRefresh: true,
      );
    }

    if (!mounted) return;
    setState(() {
      _technician = tech;
      _nearbyRequests = nearby;
      _stats = stats;
      _isLoading = false;
    });
  }

  Future<void> _changeAvailability(String newStatus) async {
    final res = await TechnicianService.setAvailabilityStatus(newStatus);
    if (res['success'] == true && mounted) {
      final updatedTech = res['technician'] as TechnicianModel;
      final nearby = await JobService.getNearbyRequestsForTechnician(
        updatedTech,
        filterBySpecialization: _filterBySpecialization,
      );
      setState(() {
        _technician = updatedTech;
        _nearbyRequests = nearby;
      });
    }
  }

  void _navigateToJobs({required String subTab}) {
    MainShellScreen.switchToTab(context, 2, jobsSubTab: subTab);
  }

  void _navigateToRequests() {
    MainShellScreen.switchToTab(context, 1);
  }

  void _navigateToEarnings() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const EarningsScreen(showBottomNav: false),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          final tween =
              Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 320),
      ),
    ).then((_) => _loadAll());
  }

  void _requestLocationPermission() {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.border),
          ),
          title: Row(
            children: [
              Icon(Icons.location_on, color: colors.copperGold, size: 24),
              const SizedBox(width: 8),
              Text(
                'Location Permission',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          content: Text(
            'FIXORA needs your location to find nearby service requests and provide accurate navigation.',
            style: TextStyle(color: colors.textSecondary, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _hasLocationPermission = false);
                Navigator.of(context).pop();
              },
              child:
                  Text('DENY', style: TextStyle(color: colors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _hasLocationPermission = true;
                  _isGpsEnabled = true;
                });
                Navigator.of(context).pop();
                _loadAll();
              },
              style:
                  ElevatedButton.styleFrom(backgroundColor: colors.copperGold),
              child: const Text('ALLOW ACCESS',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: colors.background,
        drawer: _buildDrawer(),
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: colors.copperGold))
            : RefreshIndicator(
                onRefresh: _loadAll,
                color: colors.copperGold,
                backgroundColor: colors.cardBg,
                child: SafeArea(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Container(
                      decoration: BoxDecoration(
                        // Subtle deep gradient to make the screen feel rich and less dull
                        gradient: LinearGradient(
                          colors: [
                            colors.background,
                            colors.primaryDarkTeal.withOpacity(
                                colors.isDark ? 0.28 : 0.08),
                            colors.background,
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ---------------------------------------------------
                          // 1. TOP HEADER
                          // Hamburger menu | FIXORA Expert Logo | SOS | Map | Notifications
                          // ---------------------------------------------------
                          _buildTopHeader(colors),

                          // GPS / Location Warning Banner if disabled
                          if (!_isGpsEnabled || !_hasLocationPermission)
                            _buildLocationWarningBanner(colors),

                          const SizedBox(height: 4),

                          // ---------------------------------------------------
                          // 2. TECHNICIAN PROFILE CARD
                          // Circular profile image with thin orange ring & green live dot,
                          // Name, Technician ID, Trade, and Location
                          // ---------------------------------------------------
                          _buildTechnicianProfileCard(colors),

                          const SizedBox(height: 14),

                          // ---------------------------------------------------
                          // 3. DISPATCH AVAILABILITY
                          // Available | Busy / On Job | Offline (3-button layout)
                          // ---------------------------------------------------
                          _buildDispatchAvailabilityCard(colors),

                          const SizedBox(height: 20),

                          // ---------------------------------------------------
                          // 4. NEARBY SERVICE REQUESTS HEADER & MAP RADAR
                          // Title, Radius ⚙, Live Radar, & MiniRadarMap
                          // ---------------------------------------------------
                          _buildNearbyRequestsHeader(colors),

                          const SizedBox(height: 8),

                          // Live Radar Map (same position & size ~205px)
                          _buildNearbyMap(colors),

                          const SizedBox(height: 12),

                          // ---------------------------------------------------
                          // 5. FILTER BUTTONS: [ ✓ All Nearby (N) ] [ My Trade (Category) ]
                          // ---------------------------------------------------
                          _buildFilterChips(colors),

                          const SizedBox(height: 18),

                          // ---------------------------------------------------
                          // 6. TODAY'S OVERVIEW
                          // 2x2 interactive summary cards: Today's Jobs, Pending,
                          // Completed, Earnings
                          // ---------------------------------------------------
                          _buildTodaysOverviewSection(colors),

                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // 8. BOTTOM NAVIGATION (Inline fallback if standalone)
                          // ---------------------------------------------------
                          if (widget.showBottomNav) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.0),
                              child: BottomNavBar(currentTab: 'Home'),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. TOP HEADER (Apple iPhone Glass Buttons)
  // ---------------------------------------------------------------------------
  Widget _buildTopHeader(ThemeColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Hamburger Menu (Apple Frosted Glass Squircle)
          Builder(
            builder: (btnContext) => InkWell(
              onTap: () => Scaffold.of(btnContext).openDrawer(),
              borderRadius: BorderRadius.circular(14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: colors.isDark
                          ? const Color(0xFF0F3238).withOpacity(0.55)
                          : Colors.white.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withOpacity(colors.isDark ? 0.20 : 0.55),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(colors.isDark ? 0.25 : 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(Icons.menu_rounded,
                        color: colors.copperGold, size: 23),
                  ),
                ),
              ),
            ),
          ),

          // FIXORA Expert Logo with soft halo
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors.copperGold.withOpacity(0.18),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const FixoraLogo(size: 38, withBorder: true),
          ),

          // Right Icons: SOS | Map | Notifications (Apple Frosted Glass Buttons)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Emergency SOS Button with Apple Liquid Glass Style
              GestureDetector(
                onTap: () => Navigator.of(context)
                    .pushNamed('/sos')
                    .then((_) => _loadAll()),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFFEF4444).withOpacity(0.28),
                            const Color(0xFFB91C1C).withOpacity(0.18),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.35),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEF4444).withOpacity(0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.shield_rounded,
                              color: Color(0xFFEF4444), size: 14),
                          SizedBox(width: 4),
                          Text(
                            'SOS',
                            style: TextStyle(
                              color: Color(0xFFEF4444),
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Map Icon Button (Apple Frosted Glass)
              InkWell(
                onTap: () => Navigator.of(context)
                    .pushNamed('/map')
                    .then((_) => _loadAll()),
                borderRadius: BorderRadius.circular(14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: colors.isDark
                            ? const Color(0xFF0F3238).withOpacity(0.55)
                            : Colors.white.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(colors.isDark ? 0.20 : 0.55),
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withOpacity(colors.isDark ? 0.25 : 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(Icons.map_outlined,
                          color: colors.copperGold, size: 20),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Notification Bell with Pulsing Unread Badge
              InkWell(
                onTap: () => Navigator.of(context).pushNamed('/notifications'),
                borderRadius: BorderRadius.circular(14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: colors.isDark
                            ? const Color(0xFF0F3238).withOpacity(0.55)
                            : Colors.white.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(colors.isDark ? 0.20 : 0.55),
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withOpacity(colors.isDark ? 0.25 : 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(Icons.notifications_none_rounded,
                              color: colors.copperGold, size: 20),
                          Positioned(
                            top: -3,
                            right: -3,
                            child: AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, child) {
                                return Transform.scale(
                                  scale: 0.9 + (_pulseController.value * 0.25),
                                  child: child,
                                );
                              },
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: colors.copperGold,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: colors.background, width: 1.5),
                                ),
                                child: const Center(
                                  child: Text(
                                    '3',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. TECHNICIAN PROFILE CARD
  // ---------------------------------------------------------------------------
  Widget _buildTechnicianProfileCard(ThemeColors colors) {
    final fullName = _technician?.fullName ?? 'Arun Varma';
    final displayId = _technician?.displayId ?? 'FXR-0234';
    final trade = (_technician?.specializations.isNotEmpty ?? false)
        ? _technician!.specializations.join(', ')
        : 'Expert';
    final locality = _technician?.serviceAreaLocality ??
        'Sector 48, Metro Industrial Area';
    final isAvailable = _technician?.isAvailable ?? true;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          // Subtle gradient making card surface slightly brighter than deep background
          gradient: LinearGradient(
            colors: [
              colors.cardBg,
              colors.secondaryTeal
                  .withOpacity(colors.isDark ? 0.16 : 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.border.withOpacity(0.9),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(colors.isDark ? 0.35 : 0.08),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: colors.copperGold.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: Row(
          children: [
            // Circular profile image with thin orange ring & green live indicator
            GestureDetector(
              onTap: () => Navigator.of(context).pushNamed('/profile'),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.copperGold,
                        width: 1.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.copperGold.withOpacity(0.25),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: const TechnicianAvatar(size: 52),
                  ),

                  // Small green live online indicator dot
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        return Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: isAvailable
                                ? AppColors.success
                                : const Color(0xFF94A3B8),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colors.background,
                              width: 2.2,
                            ),
                            boxShadow: isAvailable
                                ? [
                                    BoxShadow(
                                      color: AppColors.success.withOpacity(
                                          0.4 + (_pulseController.value * 0.4)),
                                      blurRadius: 6,
                                      spreadRadius:
                                          1.5 * _pulseController.value,
                                    ),
                                  ]
                                : null,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 14),

            // Technician details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fullName,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: colors.copperGold.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: colors.copperGold.withOpacity(0.5),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          displayId,
                          style: TextStyle(
                            color: colors.copperGold,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          trade,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded,
                          color: colors.copperGold, size: 14),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          locality,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. DISPATCH AVAILABILITY CARD
  // Available | Busy / On Job | Offline (3-button layout)
  // ---------------------------------------------------------------------------
  Widget _buildDispatchAvailabilityCard(ThemeColors colors) {
    final currentStatus = _technician?.availabilityStatus ?? 'AVAILABLE';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.cardBg,
              colors.primaryDarkTeal.withOpacity(colors.isDark ? 0.35 : 0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.border.withOpacity(0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(colors.isDark ? 0.3 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Title & Active Status Pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colors.copperGold,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'DISPATCH AVAILABILITY'.tr(context),
                      style: TextStyle(
                        color: colors.copperGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _getAvailabilityColor(currentStatus).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _getAvailabilityColor(currentStatus),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _getAvailabilityColor(currentStatus),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        currentStatus.tr(context),
                        style: TextStyle(
                          color: _getAvailabilityColor(currentStatus),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 3-Button Layout with Smooth Selection Animations
            Row(
              children: [
                _buildAvailabilityOption(
                  status: 'AVAILABLE',
                  label: 'Available'.tr(context),
                  icon: Icons.check_circle_rounded,
                  color: AppColors.success,
                  colors: colors,
                ),
                const SizedBox(width: 8),
                _buildAvailabilityOption(
                  status: 'BUSY',
                  label: 'Busy / On Job'.tr(context),
                  icon: Icons.engineering_rounded,
                  color: const Color(0xFFF2B66D),
                  colors: colors,
                ),
                const SizedBox(width: 8),
                _buildAvailabilityOption(
                  status: 'OFFLINE',
                  label: 'Offline'.tr(context),
                  icon: Icons.power_settings_new_rounded,
                  color: AppColors.error,
                  colors: colors,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailabilityOption({
    required String status,
    required String label,
    required IconData icon,
    required Color color,
    required ThemeColors colors,
  }) {
    final isSelected =
        (_technician?.availabilityStatus ?? 'AVAILABLE') == status;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _changeAvailability(status),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? LinearGradient(
                      colors: [
                        color.withOpacity(0.28),
                        color.withOpacity(0.12),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  : null,
              color: isSelected ? null : colors.inputBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? color : colors.border.withOpacity(0.7),
                width: isSelected ? 1.6 : 1.0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withOpacity(0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isSelected ? color : colors.textSecondary,
                  size: 17,
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color:
                          isSelected ? colors.textPrimary : colors.textSecondary,
                      fontSize: 11,
                      fontWeight:
                          isSelected ? FontWeight.w900 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getAvailabilityColor(String? status) {
    switch (status) {
      case 'AVAILABLE':
        return AppColors.success;
      case 'BUSY':
        return const Color(0xFFF2B66D);
      case 'OFFLINE':
      default:
        return AppColors.error;
    }
  }

  // ---------------------------------------------------------------------------
  // 4. NEARBY SERVICE REQUESTS HEADER & MAP RADAR
  // ---------------------------------------------------------------------------
  Widget _buildNearbyRequestsHeader(ThemeColors colors) {
    final filteredCount = _radiusFilteredRequests.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 3.5,
                  height: 13,
                  decoration: BoxDecoration(
                    color: colors.copperGold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'NEARBY SERVICE REQUESTS'.tr(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => Navigator.of(context)
                .pushNamed('/service_area')
                .then((_) => _loadAll()),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: colors.copperGold.withOpacity(0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.copperGold.withOpacity(0.65),
                  width: 1.0,
                ),
              ),
              child: Text(
                '📍 $filteredCount Nearby • $_selectedRadiusKm km',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.copperGold,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyMap(ThemeColors colors) {
    return MiniRadarMap(
      technician: _technician,
      nearbyRequests: _nearbyRequests,
      initialRadiusKm: _selectedRadiusKm,
      onRadiusChanged: (newRadius) {
        setState(() {
          _selectedRadiusKm = newRadius;
        });
      },
      height: 230, // Clean, spacious map card height
      onExpand: () => Navigator.of(context)
          .pushNamed('/map')
          .then((_) => _loadAll()),
      onSelectRequest: (req) {
        Navigator.of(context)
            .pushNamed('/request_details', arguments: req)
            .then((_) => _loadAll());
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 5. FILTER BUTTONS: [ ✓ All Nearby (N) ] [ My Trade (Category) ]
  // ---------------------------------------------------------------------------
  Widget _buildFilterChips(ThemeColors colors) {
    final primaryTrade = (_technician?.specializations.isNotEmpty ?? false)
        ? _technician!.specializations.first
        : 'Electrical';
    final isAllSelected = !_filterBySpecialization;
    final filteredCount = _radiusFilteredRequests.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        children: [
          // [ ✓ All Nearby (N) ]
          Expanded(
            child: InkWell(
              onTap: () {
                setState(() => _filterBySpecialization = false);
                _loadAll();
              },
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                decoration: BoxDecoration(
                  color: isAllSelected
                      ? colors.copperGold.withOpacity(0.24)
                      : colors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isAllSelected
                        ? colors.copperGold
                        : colors.border.withOpacity(0.7),
                    width: isAllSelected ? 1.4 : 1.0,
                  ),
                  boxShadow: isAllSelected
                      ? [
                          BoxShadow(
                            color: colors.copperGold.withOpacity(0.20),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isAllSelected) ...[
                      Icon(Icons.check_rounded,
                          color: colors.copperGold, size: 15),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        '${"All Nearby".tr(context)} ($filteredCount)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isAllSelected
                              ? colors.copperGold
                              : colors.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // [ My Trade (Electrical) ]
          Expanded(
            child: InkWell(
              onTap: () {
                setState(() => _filterBySpecialization = true);
                _loadAll();
              },
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                decoration: BoxDecoration(
                  color: !isAllSelected
                      ? colors.copperGold.withOpacity(0.24)
                      : colors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: !isAllSelected
                        ? colors.copperGold
                        : colors.border.withOpacity(0.7),
                    width: !isAllSelected ? 1.4 : 1.0,
                  ),
                  boxShadow: !isAllSelected
                      ? [
                          BoxShadow(
                            color: colors.copperGold.withOpacity(0.20),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!isAllSelected) ...[
                      Icon(Icons.check_rounded,
                          color: colors.copperGold, size: 15),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        '${"My Trade".tr(context)} (${primaryTrade.tr(context)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: !isAllSelected
                              ? colors.copperGold
                              : colors.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 7. TODAY'S OVERVIEW (2x2 Interactive Cards)
  // ---------------------------------------------------------------------------
  Widget _buildTodaysOverviewSection(ThemeColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 14,
                decoration: BoxDecoration(
                  color: colors.copperGold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "TODAY'S OVERVIEW".tr(context),
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Row 1: Today's Jobs & Pending
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            children: [
              _buildStatCard(
                "Today's Jobs".tr(context),
                '${_stats["todayJobs"] ?? 0}',
                Icons.calendar_today_outlined,
                false,
                colors,
                onTap: () => _navigateToJobs(subTab: 'active'),
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                'Pending'.tr(context),
                '${_stats["pendingJobs"] ?? 0}',
                Icons.access_time_rounded,
                false,
                colors,
                onTap: _navigateToRequests,
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Row 2: Completed & Earnings
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            children: [
              _buildStatCard(
                'Completed'.tr(context),
                '${_stats["completedJobs"] ?? 0}',
                Icons.check_circle_outline,
                false,
                colors,
                onTap: () => _navigateToJobs(subTab: 'completed'),
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                'Earnings'.tr(context),
                '₹${_stats["todayEarnings"] ?? 0}',
                Icons.account_balance_wallet_outlined,
                true,
                colors,
                onTap: _navigateToEarnings,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    bool highlight,
    ThemeColors colors, {
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: colors.copperGold.withOpacity(0.18),
          highlightColor: colors.copperGold.withOpacity(0.08),
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.cardBg,
                  highlight
                      ? colors.copperGold.withOpacity(colors.isDark ? 0.2 : 0.1)
                      : colors.secondaryTeal
                          .withOpacity(colors.isDark ? 0.18 : 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: highlight
                    ? colors.copperGold.withOpacity(0.7)
                    : colors.border.withOpacity(0.85),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withOpacity(colors.isDark ? 0.28 : 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
                if (highlight)
                  BoxShadow(
                    color: colors.copperGold.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: highlight
                        ? colors.copperGold.withOpacity(0.2)
                        : colors.secondaryTeal
                            .withOpacity(colors.isDark ? 0.25 : 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: highlight ? colors.copperGold : colors.secondaryTeal,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              highlight ? colors.copperGold : colors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // GPS Location Warning Banner
  // ---------------------------------------------------------------------------
  Widget _buildLocationWarningBanner(ThemeColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.error.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_off, color: AppColors.error, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Location services are turned off.',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                  Text(
                    'Enable GPS to discover nearby customer dispatches.',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: _requestLocationPermission,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.copperGold,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              child: const Text(
                'ENABLE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DRAWER
  // ---------------------------------------------------------------------------
  Widget _buildDrawer() {
    final colors = AppColors.of(context);
    return Drawer(
      backgroundColor: colors.cardBg,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const FixoraLogo(size: 46, withBorder: true),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.textPrimary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(color: colors.border),
            ListTile(
              leading: Icon(Icons.person_outline, color: colors.copperGold),
              title: Text('My Profile',
                  style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed('/profile');
              },
            ),
            ListTile(
              leading:
                  Icon(Icons.location_on_outlined, color: colors.copperGold),
              title: Text('Service Area & Radius',
                  style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context)
                    .pushNamed('/service_area')
                    .then((_) => _loadAll());
              },
            ),
            ListTile(
              leading: Icon(Icons.map_outlined, color: colors.copperGold),
              title: Text('Dispatch Map Radar',
                  style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed('/map').then((_) => _loadAll());
              },
            ),
            ListTile(
              leading: Icon(Icons.account_balance_wallet_outlined,
                  color: colors.copperGold),
              title: Text('Earnings & Payouts',
                  style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                _navigateToEarnings();
              },
            ),
            ListTile(
              leading: Icon(Icons.settings_outlined, color: colors.copperGold),
              title: Text('App Settings',
                  style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed('/app_settings');
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.shield_rounded, color: Color(0xFFEF4444)),
              title: const Text('Emergency SOS & Safety',
                  style: TextStyle(
                      color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed('/sos').then((_) => _loadAll());
              },
            ),
            const Spacer(),
            Divider(color: colors.border),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error),
              title: const Text('Logout',
                  style: TextStyle(
                      color: AppColors.error, fontWeight: FontWeight.bold)),
              onTap: () async {
                await AuthService.logout();
                if (context.mounted) {
                  Navigator.of(context)
                      .pushNamedAndRemoveUntil('/login', (r) => false);
                }
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
