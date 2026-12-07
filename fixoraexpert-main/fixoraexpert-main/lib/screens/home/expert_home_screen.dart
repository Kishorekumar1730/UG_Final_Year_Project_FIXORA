import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/colors.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_status_badge.dart';
import '../../widgets/fixora_stat_card.dart';
import '../../widgets/fixora_state_views.dart';
import '../../widgets/fixora_section_header.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/technician_avatar.dart';
import '../../models/technician_model.dart';
import '../../models/job_request_model.dart';
import '../../services/technician_service.dart';
import '../../services/job_service.dart';
import '../../services/auth_service.dart';
import '../../services/app_localization.dart';
import '../../services/location_service.dart';
import '../../services/fixora_api_client.dart';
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
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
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
  StreamSubscription<Position>? _positionSubscription;
  LocationSnapshot _locationSnapshot = const LocationSnapshot(
    state: LocationAccessState.loading,
  );
  double? _lastSyncedLat;
  double? _lastSyncedLon;

  // Filter option: Specialization only or All nearby
  bool _filterBySpecialization = false;
  int _selectedRadiusKm = 5; // Default: 5 km first, then 10 km

  List<JobRequestModel> get _radiusFilteredRequests {
    final tLat = _locationSnapshot.hasCoordinates
        ? _locationSnapshot.latitude!
        : (_technician?.latitude ?? 13.0827);
    final tLon = _locationSnapshot.hasCoordinates
        ? _locationSnapshot.longitude!
        : (_technician?.longitude ?? 80.2107);
    return _nearbyRequests.where((r) {
      if (r.customerLatitude == 0 && r.customerLongitude == 0) return false;
      final d = LocationService.calculateStraightLineKm(
        tLat,
        tLon,
        r.customerLatitude,
        r.customerLongitude,
      );
      return d <= _selectedRadiusKm.toDouble() + 0.2;
    }).toList();
  }

  // Real location permission state
  bool _hasLocationPermission = true;
  bool _isGpsEnabled = true;

  // Subtle pulse controller for online beacon and notifications
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _technician = TechnicianService.currentSessionSync;
    _isLoading = _technician == null;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _loadFast();
    _initLocation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _positionSubscription?.pause();
    } else if (state == AppLifecycleState.resumed) {
      _positionSubscription?.resume();
    }
  }

  Future<void> _initLocation() async {
    if (mounted) {
      setState(() {
        _locationSnapshot = const LocationSnapshot(
          state: LocationAccessState.loading,
        );
      });
    }
    final snap = await LocationService.resolveCurrentLocation();
    if (!mounted) return;
    setState(() {
      _locationSnapshot = snap;
      _isGpsEnabled = snap.state != LocationAccessState.serviceDisabled;
      _hasLocationPermission =
          snap.state != LocationAccessState.permissionDenied &&
              snap.state != LocationAccessState.permissionDeniedForever;
    });

    if (snap.hasCoordinates) {
      _syncLocationIfMoved(snap.latitude!, snap.longitude!);
      _startLocationStream();
    }
  }

  void _startLocationStream() {
    _positionSubscription?.cancel();
    _positionSubscription = LocationService.watchPositionStream().listen(
      (pos) {
        if (!mounted) return;
        setState(() {
          _locationSnapshot = LocationSnapshot(
            state: LocationAccessState.ready,
            latitude: pos.latitude,
            longitude: pos.longitude,
            accuracyMeters: pos.accuracy,
          );
          _isGpsEnabled = true;
          _hasLocationPermission = true;
        });
        _syncLocationIfMoved(pos.latitude, pos.longitude);
      },
      onError: (e) {
        debugPrint('[ExpertHomeScreen] GPS stream note: $e');
      },
    );
  }

  Future<void> _syncLocationIfMoved(double lat, double lon) async {
    if (_lastSyncedLat != null && _lastSyncedLon != null) {
      final movedKm = LocationService.calculateStraightLineKm(
        _lastSyncedLat!,
        _lastSyncedLon!,
        lat,
        lon,
      );
      if (movedKm < 0.1) return; // Only sync when moved >= 100 meters
    }
    final token = await FixoraApiClient.getToken();
    if (token == null || token.isEmpty) return;
    _lastSyncedLat = lat;
    _lastSyncedLon = lon;
    final city = _technician?.serviceAreaLocality ?? 'Chennai';
    await FixoraApiClient.updateServiceAreaDetailed(
      locality: city,
      radiusKm: _selectedRadiusKm,
      latitude: lat,
      longitude: lon,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _streamSubscription?.cancel();
    _positionSubscription?.cancel();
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
            ? SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(FixoraSpacing.lg),
                  children: const [
                    FixoraSkeletonCard(height: 84),
                    SizedBox(height: FixoraSpacing.md),
                    FixoraSkeletonCard(height: 110),
                    SizedBox(height: FixoraSpacing.md),
                    FixoraSkeletonCard(height: 175),
                    SizedBox(height: FixoraSpacing.md),
                    FixoraSkeletonCard(height: 130),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadAll,
                color: FixoraColors.primaryAccent,
                backgroundColor: FixoraColors.cardBackground,
                child: SafeArea(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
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
    );
  }

  // ---------------------------------------------------------------------------
  // 1. TOP HEADER (Apple iPhone Glass Buttons)
  // ---------------------------------------------------------------------------
  Widget _buildTopHeader(ThemeColors colors) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: FixoraSpacing.horizontalPadding(context),
        vertical: FixoraSpacing.sm,
      ),
      child: Row(
        children: [
          Builder(
            builder: (btnContext) => InkWell(
              onTap: () => Scaffold.of(btnContext).openDrawer(),
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: FixoraColors.cardBackground,
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                  border: Border.all(color: FixoraColors.border),
                ),
                child: const Icon(
                  Icons.menu_rounded,
                  color: FixoraColors.textPrimary,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: FixoraSpacing.sm),
          const FixoraLogo(size: 34, withBorder: true),
          const SizedBox(width: FixoraSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'FIXORA',
                  style: FixoraTypography.labelLarge.copyWith(
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'EXPERT',
                  style: FixoraTypography.eyebrow.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 1.6,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => Navigator.of(context)
                .pushNamed('/sos')
                .then((_) => _loadAll()),
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: FixoraColors.errorSoftFill,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                border: Border.all(
                  color: FixoraColors.error.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shield_rounded,
                    color: FixoraColors.error,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'SOS',
                    style: FixoraTypography.caption.copyWith(
                      color: FixoraColors.error,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: FixoraSpacing.xs),
          InkWell(
            onTap: () => Navigator.of(context).pushNamed('/notifications'),
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: FixoraColors.cardBackground,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                border: Border.all(color: FixoraColors.border),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: FixoraColors.textPrimary,
                    size: 21,
                  ),
                  Positioned(
                    top: 9,
                    right: 9,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: FixoraColors.primaryAccent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: FixoraColors.cardBackground,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    final isVerified =
        (_technician?.verificationStatus ?? 'approved') == 'approved';

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: FixoraSpacing.horizontalPadding(context),
      ),
      child: FixoraCard(
        onTap: () => Navigator.of(context).pushNamed('/profile'),
        padding: const EdgeInsets.all(FixoraSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isAvailable
                          ? FixoraColors.success
                          : FixoraColors.border,
                      width: 2.0,
                    ),
                  ),
                  child: const TechnicianAvatar(size: 52),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: isAvailable
                          ? FixoraColors.success
                          : FixoraColors.textMuted,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: FixoraColors.cardBackground,
                        width: 2.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: FixoraSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FixoraTypography.titleLarge,
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: FixoraColors.success,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: FixoraColors.accentSoftFill,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: FixoraColors.borderAccent,
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          displayId,
                          style: FixoraTypography.caption.copyWith(
                            color: FixoraColors.primaryAccent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      Text(
                        trade,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FixoraTypography.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: FixoraColors.textMuted,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          locality,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FixoraTypography.bodySmall.copyWith(
                            color: FixoraColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: FixoraColors.textMuted,
              size: 20,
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
      padding: EdgeInsets.symmetric(
        horizontal: FixoraSpacing.horizontalPadding(context),
      ),
      child: FixoraCard(
        padding: const EdgeInsets.all(FixoraSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'DISPATCH AVAILABILITY'.tr(context),
                  style: FixoraTypography.eyebrow.copyWith(
                    color: FixoraColors.textSecondary,
                  ),
                ),
                FixoraStatusBadge(
                  label: currentStatus.tr(context),
                  tone: currentStatus == 'AVAILABLE'
                      ? FixoraBadgeTone.success
                      : (currentStatus == 'BUSY'
                          ? FixoraBadgeTone.warning
                          : FixoraBadgeTone.error),
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: FixoraSpacing.sm),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: FixoraColors.secondaryBackground,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
                border: Border.all(color: FixoraColors.borderSubtle),
              ),
              child: Row(
                children: [
                  _buildAvailabilityOption(
                    status: 'AVAILABLE',
                    label: 'Available'.tr(context),
                    icon: Icons.check_circle_rounded,
                    color: FixoraColors.success,
                    colors: colors,
                  ),
                  const SizedBox(width: 4),
                  _buildAvailabilityOption(
                    status: 'BUSY',
                    label: 'Busy / On Job'.tr(context),
                    icon: Icons.engineering_rounded,
                    color: FixoraColors.warning,
                    colors: colors,
                  ),
                  const SizedBox(width: 4),
                  _buildAvailabilityOption(
                    status: 'OFFLINE',
                    label: 'Offline'.tr(context),
                    icon: Icons.power_settings_new_rounded,
                    color: FixoraColors.error,
                    colors: colors,
                  ),
                ],
              ),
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
      child: GestureDetector(
        onTap: () => _changeAvailability(status),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
            border: Border.all(
              color: isSelected
                  ? color.withValues(alpha: 0.6)
                  : Colors.transparent,
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected ? color : FixoraColors.textMuted,
                size: 18,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: FixoraTypography.caption.copyWith(
                    color: isSelected
                        ? FixoraColors.textPrimary
                        : FixoraColors.textMuted,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    final filteredCount = _radiusFilteredRequests.length;
    return Column(
      children: [
        MiniRadarMap(
          technician: _technician,
          nearbyRequests: _nearbyRequests,
          initialRadiusKm: _selectedRadiusKm,
          locationSnapshot: _locationSnapshot,
          onRetryLocation: _initLocation,
          onRadiusChanged: (newRadius) {
            setState(() {
              _selectedRadiusKm = newRadius;
            });
          },
          height: 190, // Balanced, interactive map container
          onExpand: () => Navigator.of(context)
              .pushNamed('/map')
              .then((_) => _loadAll()),
          onSelectRequest: (req) {
            Navigator.of(context)
                .pushNamed('/request_details', arguments: req)
                .then((_) => _loadAll());
          },
        ),
        const SizedBox(height: FixoraSpacing.xs),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: FixoraSpacing.horizontalPadding(context),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  filteredCount == 0
                      ? 'No nearby requests within $_selectedRadiusKm km'
                      : '$filteredCount active request${filteredCount == 1 ? '' : 's'} within $_selectedRadiusKm km',
                  style: FixoraTypography.bodySmall,
                ),
              ),
              TextButton.icon(
                onPressed: _navigateToRequests,
                icon: const Icon(Icons.list_alt_rounded, size: 16),
                label: const Text('View Nearby'),
                style: TextButton.styleFrom(
                  foregroundColor: FixoraColors.primaryAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
      ],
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
    final pad = FixoraSpacing.horizontalPadding(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FixoraSectionHeader(
            title: "Today's Overview".tr(context),
            subtitle: 'Live operational metrics',
          ),
          const SizedBox(height: FixoraSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FixoraStatCard(
                  title: "Today's Jobs".tr(context),
                  value: '${_stats["todayJobs"] ?? 0}',
                  icon: Icons.calendar_today_rounded,
                  accentColor: FixoraColors.secondaryAccent,
                  onTap: () => _navigateToJobs(subTab: 'active'),
                ),
              ),
              const SizedBox(width: FixoraSpacing.sm),
              Expanded(
                child: FixoraStatCard(
                  title: 'Pending'.tr(context),
                  value: '${_stats["pendingJobs"] ?? 0}',
                  icon: Icons.access_time_rounded,
                  accentColor: FixoraColors.warning,
                  onTap: _navigateToRequests,
                ),
              ),
            ],
          ),
          const SizedBox(height: FixoraSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FixoraStatCard(
                  title: 'Completed'.tr(context),
                  value: '${_stats["completedJobs"] ?? 0}',
                  icon: Icons.check_circle_outline_rounded,
                  accentColor: FixoraColors.success,
                  onTap: () => _navigateToJobs(subTab: 'completed'),
                ),
              ),
              const SizedBox(width: FixoraSpacing.sm),
              Expanded(
                child: FixoraStatCard(
                  title: 'Earnings'.tr(context),
                  value: '₹${_stats["todayEarnings"] ?? 0}',
                  icon: Icons.account_balance_wallet_rounded,
                  accentColor: FixoraColors.primaryAccent,
                  highlightBorder: true,
                  onTap: _navigateToEarnings,
                ),
              ),
            ],
          ),
        ],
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
