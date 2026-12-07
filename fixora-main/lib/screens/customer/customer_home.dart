import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../services/location_service.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_bottom_nav.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_dialogs.dart';
import '../../widgets/fixora_search_bar.dart';
import '../../widgets/fixora_section_header.dart';
import '../../widgets/fixora_status_badge.dart';
import '../../widgets/sos_button.dart';
import '../auth_selection_screen.dart';
import '../language_selection_screen.dart';
import 'about_screen.dart';
import 'add_own_service_screen.dart';
import 'book_service_screen.dart';
import 'booking_details_screen.dart';
import 'edit_profile_screen.dart';
import 'home_appliances_screen.dart';
import 'live_tracking_screen.dart';
import 'notification_settings_screen.dart';
import 'notifications_screen.dart';
import 'on_spot_booking_screen.dart';
import 'others_screen.dart';
import 'privacy_settings_screen.dart';
import 'problem_description_screen.dart';
import 'vehicle_screen.dart';

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _currentIndex = 0;
  int _promoPage = 0;
  String _searchQuery = '';
  String _serviceFilter = 'All'; // All | Vehicle | Home
  String _bookingFilter = 'All'; // All | Active | Completed | Cancelled
  bool _isLoadingBookings = false;

  final TextEditingController _searchController = TextEditingController();
  final PageController _promoController = PageController();

  static const List<FixoraNavItemData> _navItems = [
    FixoraNavItemData(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    FixoraNavItemData(
      label: 'Bookings',
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today_rounded,
    ),
    FixoraNavItemData(
      label: 'Services',
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
    ),
    FixoraNavItemData(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  static const List<_QuickSpecialData> _specials = [
    _QuickSpecialData(
      title: 'Car Puncture',
      tag: 'Roadside',
      icon: Icons.tire_repair_rounded,
      assetPath: 'assets/images/3d_icons/car_puncture.png',
    ),
    _QuickSpecialData(
      title: 'Car Breakdown',
      tag: 'Urgent',
      icon: Icons.car_crash_rounded,
      assetPath: 'assets/images/3d_icons/car_breakdown.png',
    ),
    _QuickSpecialData(
      title: 'Fan Repair & Installation',
      tag: 'Home',
      icon: Icons.wind_power_rounded,
      assetPath: 'assets/images/3d_icons/fan_repair.png',
    ),
    _QuickSpecialData(
      title: 'House Shifting',
      tag: 'Logistics',
      icon: Icons.local_shipping_rounded,
      assetPath: 'assets/images/3d_icons/house_shifting.png',
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        final appState = Provider.of<AppState>(context, listen: false);
        appState.fetchBackendCatalog();
        _refreshBookings(appState);
        appState.startRealtimeSync();
        appState.refreshNotifications();
        if (appState.effectiveServiceAddress.isEmpty) {
          appState.detectAndSuggestCustomerLocation(
            applyAsSelectedIfUnset: true,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _refreshBookings(AppState appState) async {
    if (!mounted) return;
    setState(() => _isLoadingBookings = true);
    await appState.fetchBackendBookings();
    if (mounted) {
      setState(() => _isLoadingBookings = false);
    }
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  void _openCategory(int index) {
    final Widget screen;
    if (index == 0) {
      screen = const HomeAppliancesScreen();
    } else if (index == 1) {
      screen = const VehicleScreen();
    } else {
      screen = const OthersScreen();
    }
    Navigator.of(context).push(SmoothPageRoute(page: screen));
  }

  void _openFocusedCategoryById(AppState appState, String categoryId) {
    final match = appState.categories.where((c) => c.id == categoryId).toList();
    if (match.isNotEmpty) {
      Navigator.of(context).push(
        SmoothPageRoute(
          page: ProblemDescriptionScreen(category: match.first),
        ),
      );
    } else {
      _openCategory(2);
    }
  }

  void _openFilterSheet() {
    FixoraBottomSheet.show(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            FixoraSpacing.lg,
            FixoraSpacing.sm,
            FixoraSpacing.lg,
            FixoraSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filter Services', style: FixoraTypography.titleLarge),
              const SizedBox(height: FixoraSpacing.xs),
              Text(
                'Choose a service domain to narrow your discovery.',
                style: FixoraTypography.bodySmall,
              ),
              const SizedBox(height: FixoraSpacing.md),
              Wrap(
                spacing: FixoraSpacing.xs,
                runSpacing: FixoraSpacing.xs,
                children: ['All', 'Vehicle', 'Home'].map((filter) {
                  final selected = _serviceFilter == filter;
                  return ChoiceChip(
                    label: Text(filter),
                    selected: selected,
                    selectedColor: FixoraColors.accentSoftFill,
                    backgroundColor: FixoraColors.elevatedSurface,
                    side: BorderSide(
                      color: selected
                          ? FixoraColors.primaryOrange
                          : FixoraColors.border,
                    ),
                    labelStyle: FixoraTypography.labelMedium.copyWith(
                      color: selected
                          ? FixoraColors.primaryOrange
                          : FixoraColors.textSecondary,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _serviceFilter = filter;
                        _currentIndex = 2;
                      });
                      Navigator.of(ctx).pop();
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _callPhone(String? phone) async {
    if (phone == null || phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Technician phone is unavailable yet.')),
      );
      return;
    }
    final sanitized = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri.parse('tel:$sanitized');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open phone dialer.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final userName = appState.currentUserName ?? 'Valued Guest';

    final tabs = [
      _buildHomeTab(context, userName, appState),
      _buildBookingsTab(context, appState),
      _buildServicesTab(context, appState),
      _buildProfileTab(context, userName, appState),
    ];

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: FixoraColors.primaryBackground,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _currentIndex,
            children: tabs,
          ),
        ),
        bottomNavigationBar: FixoraBottomNav(
          items: _navItems,
          currentIndex: _currentIndex,
          onTap: (index) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _currentIndex = index);
          },
        ),
      ),
    );
  }

  // --- TAB 1: HOME ---
  Widget _buildHomeTab(
    BuildContext context,
    String userName,
    AppState appState,
  ) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: FixoraColors.heroBackdropGradient,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          horizontalPad,
          FixoraSpacing.xs,
          horizontalPad,
          FixoraSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopHeader(appState),
            const SizedBox(height: 10),
            if (_searchQuery.isEmpty) ...[
              _buildGreetingHero(userName, appState),
              const SizedBox(height: 10),
            ],
            FixoraSearchBar(
              controller: _searchController,
              hintText: 'Search for services, repairs or technicians...',
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              onSubmitted: (value) =>
                  setState(() => _searchQuery = value.trim()),
              onFilterTap: _openFilterSheet,
            ),
            const SizedBox(height: 12),
            if (_searchQuery.isNotEmpty) ...[
              _buildSearchResultsSection(appState),
            ] else ...[
              _buildQuickActionsRow(appState),
              const SizedBox(height: 12),
              _buildPromoCarousel(appState),
              const SizedBox(height: 14),
              _buildAccentSectionHeader(
                title: 'Popular Services',
                actionLabel: 'View All',
                onActionTap: () => setState(() => _currentIndex = 2),
              ),
              const SizedBox(height: 10),
              _buildPopularServicesRow(),
              const SizedBox(height: 14),
              _buildAccentSectionHeader(
                title: 'Explore by Category',
              ),
              const SizedBox(height: 10),
              _buildCategoryGrid(appState),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(AppState appState) {
    return Row(
      children: [
        SizedBox(
          width: 38,
          height: 38,
          child: Image.asset(
            'assets/images/fixora_emblem.png',
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.build_circle_rounded,
              color: FixoraColors.primaryOrange,
              size: 28,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              RichText(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: FixoraTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    fontSize: 17,
                  ),
                  children: const [
                    TextSpan(
                      text: 'FIX',
                      style: TextStyle(color: FixoraColors.textPrimary),
                    ),
                    TextSpan(
                      text: 'ORA',
                      style: TextStyle(color: FixoraColors.primaryOrange),
                    ),
                  ],
                ),
              ),
              Text(
                'On-Demand Vehicle & Home Services',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FixoraTypography.caption.copyWith(
                  fontSize: 10,
                  color: FixoraColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        const FixoraCompactSosButton(),
        const SizedBox(width: 6),
        _buildHeaderNotificationButton(appState),
        const SizedBox(width: 6),
        _buildHeaderAvatarButton(appState),
      ],
    );
  }

  Widget _buildHeaderNotificationButton(AppState appState) {
    final hasUnread = appState.unreadNotificationCount > 0;
    return Material(
      color: FixoraColors.primarySurface,
      borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
      child: InkWell(
        borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
        onTap: () => Navigator.of(context).push(
          SmoothPageRoute(page: const NotificationsScreen()),
        ),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: FixoraColors.border),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                color: FixoraColors.textPrimary,
                size: 19,
              ),
              if (hasUnread)
                Positioned(
                  top: 8,
                  right: 9,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: FixoraColors.primaryOrange,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderAvatarButton(AppState appState) {
    final name = (appState.currentUserName ?? 'F').trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'F';

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _currentIndex = 3);
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: FixoraColors.accentGradient,
          border: Border.all(
            color: FixoraColors.orangeHighlight.withValues(alpha: 0.7),
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            initial,
            style: FixoraTypography.labelMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreetingHero(String userName, AppState appState) {
    final isCompact = MediaQuery.sizeOf(context).width < 360;

    return ClipRect(
      child: SizedBox(
        height: isCompact ? 126 : 136,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            if (!isCompact)
              Positioned(
                right: -6,
                top: 0,
                bottom: 0,
                width: 172,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipPath(
                      clipper: _HeroCurveClipper(),
                      child: CustomPaint(
                        painter: _HeroScenePainter(),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: 18,
                              right: 8,
                              top: 10,
                              bottom: 6,
                            ),
                            child: Image.asset(
                              'assets/images/vehicles/car_3d.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.directions_car_filled_rounded,
                                size: 48,
                                color: FixoraColors.primaryViolet,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _HeroArcPainter(),
                    ),
                  ],
                ),
              ),
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: isCompact ? 1.0 : 0.56,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _timeGreeting(),
                        style: FixoraTypography.bodyMedium.copyWith(
                          color: FixoraColors.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FixoraTypography.headlineMedium.copyWith(
                                fontSize: isCompact ? 19 : 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            color: FixoraColors.primaryViolet,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Get reliable vehicle & home services at your doorstep.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: FixoraTypography.bodySmall.copyWith(
                          color: FixoraColors.textSecondary,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _buildCustomerLocationChip(appState),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerLocationChip(AppState appState) {
    final addr = appState.effectiveServiceAddress;
    final label = appState.isDetectingLocation && addr.isEmpty
        ? 'Detecting location...'
        : (addr.isNotEmpty ? addr : 'Set service location');

    return InkWell(
      onTap: () => _showCustomerLocationSheet(appState),
      borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: FixoraColors.elevatedSurface,
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
          border: Border.all(color: FixoraColors.borderGlass),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_rounded,
              size: 13,
              color: FixoraColors.primaryViolet,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FixoraTypography.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: FixoraColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 14,
              color: FixoraColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomerLocationSheet(AppState appState) {
    final searchCtrl = TextEditingController(
      text: appState.effectiveServiceAddress,
    );
    List<CustomerLocationSuggestion> suggestions = [];
    bool isSearching = false;

    FixoraBottomSheet.show(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final savedAddr = (appState.currentUserModel?.location ?? '').trim();
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                FixoraSpacing.lg,
                FixoraSpacing.sm,
                FixoraSpacing.lg,
                FixoraSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Delivering Service To',
                    style: FixoraTypography.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose your service location for this booking without overwriting your saved home address.',
                    style: FixoraTypography.bodySmall,
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  FixoraSecondaryButton(
                    label: appState.isDetectingLocation
                        ? 'Detecting Current Location...'
                        : 'Use Current GPS Location',
                    icon: Icons.my_location_rounded,
                    accentColor: FixoraColors.primaryViolet,
                    height: FixoraSpacing.compactButtonHeight,
                    onPressed: appState.isDetectingLocation
                        ? null
                        : () async {
                            final snap = await appState
                                .detectAndSuggestCustomerLocation(
                              applyAsSelectedIfUnset: false,
                            );
                            if (snap.hasCoordinates) {
                              final addr = snap.address?.formattedAddress ??
                                  '${snap.latitude!.toStringAsFixed(4)}, ${snap.longitude!.toStringAsFixed(4)}';
                              appState.setSelectedServiceLocation(
                                address: addr,
                                latitude: snap.latitude,
                                longitude: snap.longitude,
                              );
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            } else {
                              setSheetState(() {});
                            }
                          },
                  ),
                  if (savedAddr.isNotEmpty) ...[
                    const SizedBox(height: FixoraSpacing.xs),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.home_rounded,
                        color: FixoraColors.primaryViolet,
                      ),
                      title: Text(
                        'Saved Address',
                        style: FixoraTypography.labelMedium,
                      ),
                      subtitle: Text(
                        savedAddr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FixoraTypography.bodySmall,
                      ),
                      onTap: () {
                        appState.setSelectedServiceLocation(address: savedAddr);
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ],
                  const SizedBox(height: FixoraSpacing.sm),
                  TextField(
                    controller: searchCtrl,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search city, street, or locality...',
                      suffixIcon: IconButton(
                        icon: isSearching
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.search_rounded),
                        onPressed: () async {
                          final q = searchCtrl.text.trim();
                          if (q.length < 2) return;
                          setSheetState(() => isSearching = true);
                          final res =
                              await CustomerLocationService.searchLocations(q);
                          setSheetState(() {
                            isSearching = false;
                            suggestions = res;
                          });
                        },
                      ),
                    ),
                    onSubmitted: (q) async {
                      if (q.trim().length < 2) return;
                      setSheetState(() => isSearching = true);
                      final res = await CustomerLocationService.searchLocations(
                        q.trim(),
                      );
                      setSheetState(() {
                        isSearching = false;
                        suggestions = res;
                      });
                    },
                  ),
                  if (suggestions.isNotEmpty) ...[
                    const SizedBox(height: FixoraSpacing.xs),
                    ...suggestions.map(
                      (s) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.place_rounded,
                          color: FixoraColors.primaryViolet,
                          size: 18,
                        ),
                        title: Text(
                          s.displayName,
                          style: FixoraTypography.bodyMedium,
                        ),
                        onTap: () {
                          appState.setSelectedServiceLocation(
                            address: s.displayName,
                            latitude: s.latitude,
                            longitude: s.longitude,
                          );
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showRegionSelector(AppState appState) {
    FixoraBottomSheet.show(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            FixoraSpacing.lg,
            FixoraSpacing.sm,
            FixoraSpacing.lg,
            FixoraSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Select Region & Currency', style: FixoraTypography.titleLarge),
              const SizedBox(height: FixoraSpacing.sm),
              ...appState.availableCountries.map((country) {
                final selected = country.code == appState.selectedCountry.code;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Text(
                    country.flag,
                    style: const TextStyle(fontSize: 22),
                  ),
                  title: Text(
                    '${country.name} (${country.currencySymbol})',
                    style: FixoraTypography.titleMedium.copyWith(fontSize: 15),
                  ),
                  trailing: selected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: FixoraColors.primaryOrange,
                        )
                      : null,
                  onTap: () {
                    appState.setCountry(country);
                    Navigator.of(ctx).pop();
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickActionsRow(AppState appState) {
    final actions = [
      (
        label: 'Vehicle\nServices',
        icon: Icons.directions_car_rounded,
        color: FixoraColors.primaryViolet,
        isHighlighted: true,
        onTap: () => _openCategory(1),
      ),
      (
        label: 'Home\nServices',
        icon: Icons.home_rounded,
        color: const Color(0xFF4F46E5),
        isHighlighted: false,
        onTap: () => _openCategory(0),
      ),
      (
        label: 'Schedule\nService',
        icon: Icons.calendar_month_rounded,
        color: const Color(0xFF7C3AED),
        isHighlighted: false,
        onTap: () {
          if (appState.categories.isNotEmpty) {
            Navigator.of(context).push(
              SmoothPageRoute(
                page: BookServiceScreen(category: appState.categories.first),
              ),
            );
          } else {
            _openCategory(0);
          }
        },
      ),
      (
        label: 'Our\nExperts',
        icon: Icons.star_rounded,
        color: const Color(0xFF0284C7),
        isHighlighted: false,
        onTap: () => setState(() => _currentIndex = 2),
      ),
    ];

    return Row(
      children: List.generate(actions.length, (i) {
        final action = actions[i];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == actions.length - 1 ? 0 : 8),
            child: FixoraCard(
              onTap: action.onTap,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              borderRadius: FixoraSpacing.radiusMd,
              borderColor: action.isHighlighted
                  ? FixoraColors.primaryViolet.withValues(alpha: 0.5)
                  : FixoraColors.borderGlass,
              gradient: LinearGradient(
                colors: [
                  Colors.white,
                  action.color.withValues(alpha: action.isHighlighted ? 0.14 : 0.06),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              boxShadow: action.isHighlighted
                  ? [
                      BoxShadow(
                        color: FixoraColors.primaryViolet.withValues(alpha: 0.16),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : FixoraSpacing.cardShadow,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    action.icon,
                    color: action.color,
                    size: 26,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    action.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: FixoraTypography.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: FixoraColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildPromoCarousel(AppState appState) {
    final slides = [
      (
        titleWhite: 'On-the-Spot',
        titleOrange: 'Vehicle Assistance',
        subtitle: 'Puncture, Breakdown, Battery & More',
        asset: 'assets/images/3d_icons/car_breakdown.png',
        onTap: () => _openCategory(1),
      ),
      (
        titleWhite: 'Home Appliance &',
        titleOrange: 'Electrical Care',
        subtitle: 'AC, Washer, Fan & Wiring Experts',
        asset: 'assets/images/appliances/washing_machine_3d.png',
        onTap: () => _openCategory(0),
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 160,
          child: PageView.builder(
            controller: _promoController,
            itemCount: slides.length,
            onPageChanged: (idx) => setState(() => _promoPage = idx),
            itemBuilder: (context, index) {
              final slide = slides[index];
              return FixoraCard(
                onTap: slide.onTap,
                gradient: FixoraColors.promoCardGradient,
                borderColor: FixoraColors.borderGlass,
                padding: const EdgeInsets.symmetric(
                  horizontal: FixoraSpacing.md,
                  vertical: 12,
                ),
                borderRadius: FixoraSpacing.radiusLg,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            slide.titleWhite,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.titleLarge.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            slide.titleOrange,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.titleLarge.copyWith(
                              color: FixoraColors.primaryViolet,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            slide.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.bodySmall.copyWith(
                              fontSize: 12,
                              color: FixoraColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              gradient: FixoraColors.accentGradient,
                              borderRadius: BorderRadius.circular(
                                FixoraSpacing.radiusPill,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Book Now',
                                    style:
                                        FixoraTypography.labelMedium.copyWith(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: FixoraSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: double.infinity,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.65),
                          borderRadius:
                              BorderRadius.circular(FixoraSpacing.radiusMd),
                          border: Border.all(color: FixoraColors.borderGlass),
                        ),
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(FixoraSpacing.radiusSm),
                          child: Image.asset(
                            slide.asset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.handyman_rounded,
                              color: FixoraColors.primaryViolet,
                              size: 40,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (idx) {
            final active = idx == _promoPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              width: active ? 18 : 6,
              decoration: BoxDecoration(
                color: active
                    ? FixoraColors.primaryOrange
                    : FixoraColors.border,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildAccentSectionHeader({
    required String title,
    String? actionLabel,
    VoidCallback? onActionTap,
  }) {
    return Row(
      children: [
        Container(
          width: 3.5,
          height: 18,
          decoration: BoxDecoration(
            color: FixoraColors.primaryOrange,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: FixoraTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          InkWell(
            onTap: onActionTap,
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel,
                    style: FixoraTypography.labelMedium.copyWith(
                      color: FixoraColors.primaryOrange,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: FixoraColors.primaryOrange,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPopularServicesRow() {
    final visibleSpecials = _specials.take(3).toList();
    return Row(
      children: List.generate(visibleSpecials.length, (index) {
        final special = visibleSpecials[index];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: index == visibleSpecials.length - 1 ? 0 : 8,
            ),
            child: FixoraCard(
              isGlass: true,
              onTap: () {
                Navigator.of(context).push(
                  SmoothPageRoute(
                    page: OnSpotBookingScreen(serviceName: special.title),
                  ),
                );
              },
              padding: EdgeInsets.zero,
              borderRadius: FixoraSpacing.radiusMd,
              child: SizedBox(
                height: 138,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 76,
                      width: double.infinity,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(FixoraSpacing.radiusMd),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Transform.scale(
                                    scale: 1.28,
                                    child: Image.asset(
                                      special.assetPath,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Icon(
                                        special.icon,
                                        color: FixoraColors.primaryOrange,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          FixoraColors.primarySurface
                                              .withValues(alpha: 0.65),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 8,
                            bottom: -12,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: FixoraColors.primaryOrange,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: FixoraColors.primarySurface,
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                special.icon,
                                color: Colors.white,
                                size: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                        child: Text(
                          special.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: FixoraTypography.labelMedium.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildCategoryGrid(AppState appState) {
    final categories = [
      (
        title: 'Home\nAppliances',
        asset: 'assets/images/appliances/washing_machine_3d.png',
        onTap: () => _openCategory(0),
      ),
      (
        title: 'Vehicle\nServices',
        asset: 'assets/images/vehicles/car_3d.png',
        onTap: () => _openCategory(1),
      ),
      (
        title: 'Electrical',
        asset: 'assets/images/others/electrician_3d.png',
        onTap: () => _openFocusedCategoryById(appState, 'electrical-services'),
      ),
      (
        title: 'Plumbing',
        asset: 'assets/images/others/plumbing_3d.png',
        onTap: () => _openFocusedCategoryById(appState, 'plumbing-services'),
      ),
    ];

    return Row(
      children: List.generate(categories.length, (index) {
        final cat = categories[index];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: index == categories.length - 1 ? 0 : 8,
            ),
            child: FixoraCard(
              isGlass: true,
              onTap: cat.onTap,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              borderRadius: FixoraSpacing.radiusMd,
              child: SizedBox(
                height: 84,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 46,
                      width: double.infinity,
                      child: Image.asset(
                        cat.asset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.home_repair_service_rounded,
                          color: FixoraColors.primaryViolet,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Center(
                        child: Text(
                          cat.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: FixoraTypography.caption.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: FixoraColors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // --- SEARCH RESULTS ---
  Widget _buildSearchResultsSection(AppState appState) {
    final query = _searchQuery.toLowerCase();

    final matchingSpecials = _specials
        .where((s) => s.title.toLowerCase().contains(query))
        .toList();

    final List<({ServiceCategory category, ServiceItem item})> matchingServices =
        [];
    for (final cat in appState.categories) {
      for (final item in cat.items) {
        if (item.name.toLowerCase().contains(query) ||
            item.description.toLowerCase().contains(query) ||
            cat.name.toLowerCase().contains(query)) {
          matchingServices.add((category: cat, item: item));
        }
      }
    }

    if (matchingSpecials.isEmpty && matchingServices.isEmpty) {
      return FixoraEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matching services',
        message:
            'Try searching AC repair, brake, oil change, plumbing, or clear to browse all.',
        actionLabel: 'Browse Categories',
        onAction: () {
          _searchController.clear();
          setState(() => _searchQuery = '');
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FixoraSectionHeader(
          eyebrow: 'SEARCH RESULTS',
          title: '${matchingSpecials.length + matchingServices.length} found',
          actionLabel: 'Clear',
          onActionTap: () {
            _searchController.clear();
            setState(() => _searchQuery = '');
          },
        ),
        const SizedBox(height: FixoraSpacing.sm),
        ...matchingSpecials.map((special) {
          return Padding(
            padding: const EdgeInsets.only(bottom: FixoraSpacing.sm),
            child: FixoraCard(
              isGlass: true,
              onTap: () => Navigator.of(context).push(
                SmoothPageRoute(
                  page: OnSpotBookingScreen(serviceName: special.title),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: FixoraColors.elevatedSurface,
                      borderRadius: BorderRadius.circular(
                        FixoraSpacing.radiusSm,
                      ),
                    ),
                    child: Image.asset(special.assetPath, fit: BoxFit.contain),
                  ),
                  const SizedBox(width: FixoraSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(special.title, style: FixoraTypography.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          'Instant On-the-Spot Dispatch',
                          style: FixoraTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const FixoraStatusBadge(
                    label: 'Express',
                    tone: FixoraBadgeTone.accent,
                    compact: true,
                  ),
                ],
              ),
            ),
          );
        }),
        ...matchingServices.map((match) {
          return Padding(
            padding: const EdgeInsets.only(bottom: FixoraSpacing.sm),
            child: FixoraCard(
              isGlass: true,
              onTap: () {
                final orderedItems = [
                  match.item,
                  ...match.category.items.where((i) => i.id != match.item.id),
                ];
                final focusedCategory = ServiceCategory(
                  id: match.category.id,
                  name: match.category.name,
                  iconName: match.category.iconName,
                  description: match.category.description,
                  isHome: match.category.isHome,
                  items: orderedItems,
                );
                Navigator.of(context).push(
                  SmoothPageRoute(
                    page: ProblemDescriptionScreen(category: focusedCategory),
                  ),
                );
              },
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: FixoraColors.accentSoftFill,
                      borderRadius: BorderRadius.circular(
                        FixoraSpacing.radiusSm,
                      ),
                    ),
                    child: Icon(
                      match.category.isHome
                          ? Icons.home_repair_service_rounded
                          : Icons.directions_car_rounded,
                      color: FixoraColors.primaryOrange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: FixoraSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          match.item.name,
                          style: FixoraTypography.titleMedium.copyWith(
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${match.category.name} • ${match.item.duration}',
                          style: FixoraTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: FixoraSpacing.xs),
                  Text(
                    appState.formatPrice(match.item.basePrice),
                    style: FixoraTypography.titleMedium.copyWith(
                      color: FixoraColors.primaryOrange,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // --- TAB 2: BOOKINGS ---
  Widget _buildBookingsTab(BuildContext context, AppState appState) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    final filteredBookings = appState.bookings.where((b) {
      if (_bookingFilter == 'Active') {
        return b.status == BookingStatus.findingProvider ||
            b.status == BookingStatus.providerAssigned ||
            b.status == BookingStatus.arrived ||
            b.status == BookingStatus.inProgress;
      }
      if (_bookingFilter == 'Completed') {
        return b.status == BookingStatus.completed;
      }
      if (_bookingFilter == 'Cancelled') {
        return b.status == BookingStatus.cancelled;
      }
      return true;
    }).toList();

    return RefreshIndicator(
      color: FixoraColors.primaryOrange,
      backgroundColor: FixoraColors.secondaryBackground,
      onRefresh: () => _refreshBookings(appState),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              FixoraSpacing.md,
              horizontalPad,
              FixoraSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: FixoraPageHeader(
                          eyebrow: 'MY BOOKINGS',
                          title: 'Service History & Live Jobs',
                        ),
                      ),
                      const FixoraCompactSosButton(),
                      const SizedBox(width: 8),
                      FixoraIconButton(
                        icon: Icons.refresh_rounded,
                        size: 38,
                        iconSize: 18,
                        tooltip: 'Refresh bookings',
                        onPressed: () => _refreshBookings(appState),
                      ),
                    ],
                  ),
                  const SizedBox(height: FixoraSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children:
                          ['All', 'Active', 'Completed', 'Cancelled'].map((f) {
                        final selected = _bookingFilter == f;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(f),
                            selected: selected,
                            selectedColor: FixoraColors.accentSoftFill,
                            backgroundColor: FixoraColors.primarySurface,
                            side: BorderSide(
                              color: selected
                                  ? FixoraColors.primaryOrange
                                  : FixoraColors.border,
                            ),
                            labelStyle: FixoraTypography.labelMedium.copyWith(
                              fontSize: 12.5,
                              color: selected
                                  ? FixoraColors.primaryOrange
                                  : FixoraColors.textSecondary,
                            ),
                            onSelected: (_) =>
                                setState(() => _bookingFilter = f),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoadingBookings && appState.bookings.isEmpty)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              sliver: SliverList.separated(
                itemCount: 3,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: FixoraSpacing.sm),
                itemBuilder: (_, _) => const FixoraSkeletonBox(height: 132),
              ),
            )
          else if (filteredBookings.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: FixoraEmptyState(
                icon: Icons.receipt_long_rounded,
                title: _bookingFilter == 'All'
                    ? 'No bookings yet'
                    : 'No $_bookingFilter bookings',
                message:
                    'Your active dispatches and past repair invoices will appear here.',
                actionLabel: 'Explore Services',
                onAction: () => setState(() => _currentIndex = 0),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                FixoraSpacing.xs,
                horizontalPad,
                FixoraSpacing.xl,
              ),
              sliver: SliverList.separated(
                itemCount: filteredBookings.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: FixoraSpacing.sm),
                itemBuilder: (context, index) =>
                    _buildBookingCard(filteredBookings[index], appState),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(Booking booking, AppState appState) {
    final isTrackable = booking.status == BookingStatus.providerAssigned ||
        booking.status == BookingStatus.arrived ||
        booking.status == BookingStatus.inProgress;

    return FixoraCard(
      isGlass: true,
      onTap: () {
        Navigator.of(context).push(
          SmoothPageRoute(
            page: BookingDetailsScreen(booking: booking),
          ),
        );
      },
      borderColor: booking.status == BookingStatus.findingProvider
          ? FixoraColors.warning.withValues(alpha: 0.4)
          : FixoraColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FixoraTypography.caption.copyWith(
                    color: FixoraColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FixoraStatusBadge.fromBookingStatus(
                booking.status,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: FixoraSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.serviceName,
                      style: FixoraTypography.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      booking.category,
                      style: FixoraTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: FixoraSpacing.sm),
              Text(
                appState.formatPrice(booking.price),
                style: FixoraTypography.titleLarge.copyWith(
                  color: FixoraColors.primaryOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: FixoraSpacing.sm),
          const Divider(),
          const SizedBox(height: FixoraSpacing.sm),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 15,
                color: FixoraColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${booking.date} • ${booking.timeSlot}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FixoraTypography.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: FixoraColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FixoraTypography.bodySmall,
                ),
              ),
            ],
          ),
          if (booking.providerName != null) ...[
            const SizedBox(height: FixoraSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: FixoraSpacing.sm,
                vertical: FixoraSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: FixoraColors.elevatedSurface,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                border: Border.all(color: FixoraColors.borderSubtle),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 16,
                    backgroundColor: FixoraColors.accentSoftFill,
                    child: Icon(
                      Icons.engineering_rounded,
                      size: 16,
                      color: FixoraColors.primaryOrange,
                    ),
                  ),
                  const SizedBox(width: FixoraSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.providerName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FixoraTypography.labelMedium.copyWith(
                            fontSize: 13,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 12,
                              color: FixoraColors.warning,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${booking.providerRating ?? 4.9}',
                              style: FixoraTypography.caption,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  FixoraIconButton(
                    icon: Icons.phone_in_talk_rounded,
                    size: 36,
                    iconSize: 16,
                    iconColor: FixoraColors.successGreen,
                    tooltip: 'Call technician',
                    onPressed: () => _callPhone(booking.providerPhone),
                  ),
                ],
              ),
            ),
          ],
          if (isTrackable) ...[
            const SizedBox(height: FixoraSpacing.sm),
            FixoraSecondaryButton(
              label: 'Track Live Location',
              icon: Icons.my_location_rounded,
              accentColor: FixoraColors.primaryOrange,
              height: FixoraSpacing.compactButtonHeight,
              onPressed: () {
                Navigator.of(context).push(
                  SmoothPageRoute(
                    page: LiveTrackingScreen(booking: booking),
                  ),
                );
              },
            ),
          ] else if (booking.status == BookingStatus.findingProvider) ...[
            const SizedBox(height: FixoraSpacing.sm),
            FixoraSecondaryButton(
              label: 'Cancel Request',
              icon: Icons.close_rounded,
              accentColor: FixoraColors.emergencyRed,
              height: FixoraSpacing.compactButtonHeight,
              onPressed: () async {
                final confirmed = await FixoraDialog.showConfirm(
                  context: context,
                  title: 'Cancel Booking?',
                  message:
                      'Are you sure you want to cancel ${booking.serviceName}?',
                  confirmLabel: 'Cancel Booking',
                  cancelLabel: 'Keep',
                  icon: Icons.warning_amber_rounded,
                  isDestructive: true,
                );
                if (confirmed == true) {
                  await appState.cancelBookingOnBackend(booking.id);
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  // --- TAB 3: SERVICES DIRECTORY ---
  Widget _buildServicesTab(BuildContext context, AppState appState) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    final filteredCategories = appState.categories.where((cat) {
      if (_serviceFilter == 'Vehicle') return !cat.isHome;
      if (_serviceFilter == 'Home') return cat.isHome;
      return true;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            FixoraSpacing.md,
            horizontalPad,
            FixoraSpacing.sm,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: FixoraPageHeader(
                        eyebrow: 'SERVICE DIRECTORY',
                        title: 'All FIXORA Services',
                      ),
                    ),
                    const FixoraCompactSosButton(),
                  ],
                ),
                const SizedBox(height: FixoraSpacing.sm),
                Row(
                  children: ['All', 'Vehicle', 'Home'].map((filter) {
                    final selected = _serviceFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        selectedColor: FixoraColors.accentSoftFill,
                        backgroundColor: FixoraColors.primarySurface,
                        side: BorderSide(
                          color: selected
                              ? FixoraColors.primaryOrange
                              : FixoraColors.border,
                        ),
                        labelStyle: FixoraTypography.labelMedium.copyWith(
                          fontSize: 12.5,
                          color: selected
                              ? FixoraColors.primaryOrange
                              : FixoraColors.textSecondary,
                        ),
                        onSelected: (_) =>
                            setState(() => _serviceFilter = filter),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            FixoraSpacing.xs,
            horizontalPad,
            FixoraSpacing.xl,
          ),
          sliver: SliverList.separated(
            itemCount: filteredCategories.length + 1,
            separatorBuilder: (_, _) =>
                const SizedBox(height: FixoraSpacing.sm),
            itemBuilder: (context, index) {
              if (index == filteredCategories.length) {
                return FixoraCard(
                  isGlass: true,
                  onTap: () => Navigator.of(context).push(
                    SmoothPageRoute(page: const AddOwnServiceScreen()),
                  ),
                  borderColor: FixoraColors.primaryOrange.withValues(alpha: 0.4),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: FixoraColors.accentSoftFill,
                          borderRadius:
                              BorderRadius.circular(FixoraSpacing.radiusSm),
                        ),
                        child: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: FixoraColors.primaryOrange,
                        ),
                      ),
                      const SizedBox(width: FixoraSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Request a Custom Service',
                              style: FixoraTypography.titleMedium,
                            ),
                            Text(
                              'Need something specific? Describe your issue.',
                              style: FixoraTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: FixoraColors.primaryOrange,
                      ),
                    ],
                  ),
                );
              }

              final cat = filteredCategories[index];
              return FixoraCard(
                isGlass: true,
                onTap: () => Navigator.of(context).push(
                  SmoothPageRoute(
                    page: ProblemDescriptionScreen(category: cat),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: cat.isHome
                            ? FixoraColors.secondaryBlue.withValues(alpha: 0.14)
                            : FixoraColors.accentSoftFill,
                        borderRadius:
                            BorderRadius.circular(FixoraSpacing.radiusMd),
                      ),
                      child: Icon(
                        cat.isHome
                            ? Icons.home_repair_service_rounded
                            : Icons.directions_car_rounded,
                        color: cat.isHome
                            ? FixoraColors.secondaryBlue
                            : FixoraColors.primaryOrange,
                      ),
                    ),
                    const SizedBox(width: FixoraSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(cat.name, style: FixoraTypography.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            '${cat.items.length} services • ${cat.description}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: FixoraColors.textMuted,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // --- TAB 4: PROFILE ---
  Widget _buildProfileTab(
    BuildContext context,
    String userName,
    AppState appState,
  ) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);
    final user = appState.currentUserModel;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        FixoraSpacing.md,
        horizontalPad,
        FixoraSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Expanded(
                child: FixoraPageHeader(
                  eyebrow: 'ACCOUNT',
                  title: 'Profile & Preferences',
                ),
              ),
              FixoraCompactSosButton(),
            ],
          ),
          const SizedBox(height: FixoraSpacing.md),
          FixoraCard(
            gradient: FixoraColors.promoCardGradient,
            borderColor: FixoraColors.primaryOrange.withValues(alpha: 0.3),
            padding: const EdgeInsets.all(FixoraSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: FixoraColors.primaryOrange.withValues(alpha: 0.16),
                    border: Border.all(
                      color: FixoraColors.primaryOrange,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: FixoraColors.primaryOrange,
                    size: 30,
                  ),
                ),
                const SizedBox(width: FixoraSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FixoraTypography.titleLarge,
                      ),
                      if (user?.email.isNotEmpty == true) ...[
                        const SizedBox(height: 2),
                        Text(
                          user!.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FixoraTypography.bodySmall,
                        ),
                      ],
                      const SizedBox(height: FixoraSpacing.xs),
                      const FixoraStatusBadge(
                        label: 'Verified Member',
                        tone: FixoraBadgeTone.success,
                        compact: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: FixoraSpacing.md),
          _buildProfileMenuItem(
            icon: Icons.public_rounded,
            title: 'Region & Currency',
            subtitle:
                '${appState.selectedCountry.flag} ${appState.selectedCountry.name} (${appState.selectedCountry.currencySymbol})',
            onTap: () => _showRegionSelector(appState),
          ),
          _buildProfileMenuItem(
            icon: Icons.person_outline_rounded,
            title: 'Edit profile',
            subtitle: 'Update name, phone & saved address',
            onTap: () => Navigator.of(context).push(
              SmoothPageRoute(page: const EditProfileScreen()),
            ),
          ),
          _buildProfileMenuItem(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle: 'Booking alerts & chime preferences',
            onTap: () => Navigator.of(context).push(
              SmoothPageRoute(page: const NotificationSettingsScreen()),
            ),
          ),
          _buildProfileMenuItem(
            icon: Icons.lock_outline_rounded,
            title: 'Privacy setting',
            subtitle: 'Location access & data controls',
            onTap: () => Navigator.of(context).push(
              SmoothPageRoute(page: const PrivacySettingsScreen()),
            ),
          ),
          _buildProfileMenuItem(
            icon: Icons.translate_rounded,
            title: 'Language',
            subtitle:
                'App localization (${appState.selectedLanguageCode.toUpperCase()})',
            onTap: () => Navigator.of(context).push(
              SmoothPageRoute(
                page: const LanguageSelectionScreen(isFromOnboarding: false),
              ),
            ),
          ),
          _buildProfileMenuItem(
            icon: Icons.info_outline_rounded,
            title: 'About',
            subtitle: 'Platform overview & project details',
            onTap: () => Navigator.of(context).push(
              SmoothPageRoute(page: const AboutScreen()),
            ),
          ),
          const SizedBox(height: FixoraSpacing.md),
          _buildProfileMenuItem(
            icon: Icons.logout_rounded,
            title: 'Sign out',
            subtitle: 'Return to role & sign-in selection',
            isLogout: true,
            onTap: () async {
              final confirmed = await FixoraDialog.showConfirm(
                context: context,
                title: 'Sign out?',
                message: 'Are you sure you want to sign out of FIXORA?',
                confirmLabel: 'Sign out',
                cancelLabel: 'Stay',
                icon: Icons.logout_rounded,
                isDestructive: true,
              );
              if (confirmed == true && context.mounted) {
                await AuthService().signOut();
                if (!context.mounted) return;
                appState.logout();
                Navigator.of(context).pushAndRemoveUntil(
                  SmoothPageRoute(page: const AuthSelectionScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProfileMenuItem({
    required IconData icon,
    required String title,
    String? subtitle,
    bool isLogout = false,
    VoidCallback? onTap,
  }) {
    final accent =
        isLogout ? FixoraColors.emergencyRed : FixoraColors.primaryOrange;
    return Padding(
      padding: const EdgeInsets.only(bottom: FixoraSpacing.sm),
      child: FixoraCard(
        isGlass: !isLogout,
        onTap: onTap,
        borderColor: isLogout
            ? FixoraColors.emergencyRed.withValues(alpha: 0.35)
            : FixoraColors.border,
        padding: const EdgeInsets.symmetric(
          horizontal: FixoraSpacing.md,
          vertical: FixoraSpacing.sm,
        ),
        borderRadius: FixoraSpacing.radiusMd,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: FixoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FixoraTypography.titleMedium.copyWith(
                      fontSize: 15,
                      color: isLogout
                          ? FixoraColors.emergencyRed
                          : FixoraColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FixoraTypography.caption,
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isLogout
                  ? FixoraColors.emergencyRed.withValues(alpha: 0.7)
                  : FixoraColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..moveTo(size.width * 0.04, size.height)
      ..quadraticBezierTo(
        size.width * 0.16,
        size.height * 0.22,
        size.width,
        size.height * 0.04,
      )
      ..lineTo(size.width, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _HeroScenePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Clean soft lavender-to-white radial backdrop inside the curved hero region
    final skyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.35, 0.1),
        radius: 0.95,
        colors: [
          FixoraColors.primaryViolet.withValues(alpha: 0.18),
          const Color(0xFFEDE9FE),
          FixoraColors.primaryBackground,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeroArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final arcPath = Path()
      ..moveTo(size.width * 0.04, size.height)
      ..quadraticBezierTo(
        size.width * 0.16,
        size.height * 0.22,
        size.width,
        size.height * 0.04,
      );

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
      ..shader = LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          FixoraColors.primaryOrange.withValues(alpha: 0.0),
          FixoraColors.primaryOrange.withValues(alpha: 0.6),
          FixoraColors.orangeHighlight.withValues(alpha: 0.35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          FixoraColors.primaryOrange.withValues(alpha: 0.05),
          FixoraColors.orangeHighlight,
          FixoraColors.primaryOrange.withValues(alpha: 0.65),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(arcPath, glowPaint);
    canvas.drawPath(arcPath, arcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _QuickSpecialData {
  final String title;
  final String tag;
  final IconData icon;
  final String assetPath;

  const _QuickSpecialData({
    required this.title,
    required this.tag,
    required this.icon,
    required this.assetPath,
  });
}
