import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/user_model.dart';
import '../services/sos_service.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/realtime_sync_service.dart';

enum UserRole {
  none,
  customer,
  provider,
}

enum BookingStatus {
  findingProvider,
  providerAssigned,
  arrived,
  inProgress,
  completed,
  cancelled,
}

class Booking {
  final String id;
  final String category;
  final String serviceName;
  final double price;
  final String date;
  final String timeSlot;
  final String address;
  final String customerName;
  BookingStatus status;
  String? providerId;
  String? providerName;
  String? providerPhone;
  double? providerRating;
  String? serviceSlug;
  String? problemDescription;

  Booking({
    required this.id,
    required this.category,
    required this.serviceName,
    required this.price,
    required this.date,
    required this.timeSlot,
    required this.address,
    required this.customerName,
    this.status = BookingStatus.findingProvider,
    this.providerId,
    this.providerName,
    this.providerPhone,
    this.providerRating,
    this.serviceSlug,
    this.problemDescription,
  });
}

class ServiceCategory {
  final String id;
  final String name;
  final String iconName;
  final String description;
  final List<ServiceItem> items;
  final bool isHome; // true for Home, false for Auto

  ServiceCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.description,
    required this.items,
    required this.isHome,
  });
}

class ServiceItem {
  final String id;
  final int? backendId;
  final String slug;
  final String name;
  final double basePrice;
  final String duration;
  final String description;

  ServiceItem({
    required this.id,
    this.backendId,
    String? slug,
    required this.name,
    required this.basePrice,
    required this.duration,
    required this.description,
  }) : slug = slug ?? id;
}

class CountryData {
  final String code;
  final String name;
  final String currencySymbol;
  final double exchangeRate;
  final String flag;

  CountryData({
    required this.code,
    required this.name,
    required this.currencySymbol,
    required this.exchangeRate,
    required this.flag,
  });
}



class AppState extends ChangeNotifier {
  final SosService _sosService = SosService();

  // Country & Currency State
  final List<CountryData> availableCountries = [
    CountryData(code: 'IN', name: 'India', currencySymbol: '₹', exchangeRate: 83.50, flag: '🇮🇳'),
    CountryData(code: 'US', name: 'United States', currencySymbol: '\$', exchangeRate: 1.0, flag: '🇺🇸'),
    CountryData(code: 'UK', name: 'United Kingdom', currencySymbol: '£', exchangeRate: 0.79, flag: '🇬🇧'),
    CountryData(code: 'AE', name: 'United Arab Emirates', currencySymbol: 'د.إ', exchangeRate: 3.67, flag: '🇦🇪'),
    CountryData(code: 'EU', name: 'Europe', currencySymbol: '€', exchangeRate: 0.92, flag: '🇪🇺'),
    CountryData(code: 'CN', name: 'China', currencySymbol: '¥', exchangeRate: 7.24, flag: '🇨🇳'),
  ];

  late CountryData _selectedCountry;

  AppState() {
    _selectedCountry = availableCountries[0]; // Now defaults to India
  }

  CountryData get selectedCountry => _selectedCountry;

  void setCountry(CountryData country) {
    _selectedCountry = country;
    notifyListeners();
  }

  String formatPrice(double basePriceInUSD) {
    final converted = basePriceInUSD * _selectedCountry.exchangeRate;
    return '${_selectedCountry.currencySymbol}${converted.toStringAsFixed(2)}';
  }

  // Language State
  String _selectedLanguageCode = 'en'; // default to English

  String get selectedLanguageCode => _selectedLanguageCode;

  void setLanguage(String langCode) {
    _selectedLanguageCode = langCode;
    notifyListeners();
  }

  // Authentication State
  UserRole _currentRole = UserRole.none;
  String? _currentUserEmail;
  String? _currentUserName;
  UserModel? _currentUserModel;

  UserRole get currentRole => _currentRole;
  String? get currentUserEmail => _currentUserEmail;
  String? get currentUserName => _currentUserName;
  UserModel? get currentUserModel => _currentUserModel;

  void setUserModel(UserModel userModel) {
    _currentUserModel = userModel;
    _currentRole = userModel.role;
    _currentUserEmail = userModel.email;
    _currentUserName = userModel.fullName.isNotEmpty ? userModel.fullName : userModel.email.split('@')[0];
    notifyListeners();
    if (userModel.role == UserRole.customer) {
      startRealtimeSync();
    }
  }

  // Real-time Notifications & Sync State
  final List<FixoraNotificationItem> _notifications = [];
  int _unreadNotificationCount = 0;

  List<FixoraNotificationItem> get notifications =>
      List.unmodifiable(_notifications);
  int get unreadNotificationCount => _unreadNotificationCount;

  Future<void> startRealtimeSync() async {
    final sync = RealtimeSyncService();
    sync.onRealtimeEvent = (event) {
      final eventType = (event['event_type'] as String? ?? '');
      if (eventType.startsWith('booking.') ||
          eventType.startsWith('notification.')) {
        fetchBackendBookings();
        refreshNotifications();
      }
    };
    await sync.registerCurrentFcmToken();
    await sync.connectWebSocket();
  }

  void stopRealtimeSync() {
    final sync = RealtimeSyncService();
    sync.disconnect();
    sync.unregisterFcmToken();
    _notifications.clear();
    _unreadNotificationCount = 0;
  }

  Future<void> refreshNotifications() async {
    try {
      final token = await ApiService().getToken();
      if (token == null || token.isEmpty) return;
      final res = await RealtimeSyncService().fetchNotifications();
      _notifications
        ..clear()
        ..addAll(res.items);
      _unreadNotificationCount = res.unreadCount;
      notifyListeners();
    } catch (e) {
      debugPrint('[AppState] Notification refresh note: $e');
    }
  }

  Future<void> markNotificationRead(int id) async {
    try {
      await RealtimeSyncService().markAsRead(id);
      final idx = _notifications.indexWhere((n) => n.id == id);
      if (idx != -1 && !_notifications[idx].isRead) {
        final old = _notifications[idx];
        _notifications[idx] = FixoraNotificationItem(
          id: old.id,
          eventType: old.eventType,
          title: old.title,
          body: old.body,
          bookingId: old.bookingId,
          bookingReference: old.bookingReference,
          isRead: true,
          createdAt: old.createdAt,
        );
        if (_unreadNotificationCount > 0) _unreadNotificationCount--;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AppState] Mark notification read note: $e');
    }
  }

  Future<void> markAllNotificationsRead() async {
    try {
      await RealtimeSyncService().markAllAsRead();
      for (int i = 0; i < _notifications.length; i++) {
        final old = _notifications[i];
        _notifications[i] = FixoraNotificationItem(
          id: old.id,
          eventType: old.eventType,
          title: old.title,
          body: old.body,
          bookingId: old.bookingId,
          bookingReference: old.bookingReference,
          isRead: true,
          createdAt: old.createdAt,
        );
      }
      _unreadNotificationCount = 0;
      notifyListeners();
    } catch (e) {
      debugPrint('[AppState] Mark all notifications read note: $e');
    }
  }

  // Separated Location Architecture:
  // 1. Saved Address: _currentUserModel?.location (persisted in profile)
  // 2. Device GPS Location: _detectedGpsAddress / _detectedGpsLat / _detectedGpsLng
  // 3. Selected Service Location: _selectedServiceAddress / _selectedServiceLat / _selectedServiceLng
  String? _detectedGpsAddress;
  double? _detectedGpsLat;
  double? _detectedGpsLng;
  double? _detectedGpsAccuracy;

  String? _selectedServiceAddress;
  double? _selectedServiceLat;
  double? _selectedServiceLng;

  bool _isDetectingLocation = false;
  CustomerLocationState? _locationAccessState;
  String? _locationStatusMessage;

  String? get detectedGpsAddress => _detectedGpsAddress;
  double? get detectedGpsLat => _detectedGpsLat;
  double? get detectedGpsLng => _detectedGpsLng;
  double? get detectedGpsAccuracy => _detectedGpsAccuracy;

  String? get selectedServiceAddress => _selectedServiceAddress;
  double? get selectedServiceLat => _selectedServiceLat;
  double? get selectedServiceLng => _selectedServiceLng;

  bool get isDetectingLocation => _isDetectingLocation;
  CustomerLocationState? get locationAccessState => _locationAccessState;
  String? get locationStatusMessage => _locationStatusMessage;

  /// Effective service address for discovery & booking without overwriting saved home address.
  String get effectiveServiceAddress {
    final selected = (_selectedServiceAddress ?? '').trim();
    if (selected.isNotEmpty) return selected;
    final saved = (_currentUserModel?.location ?? '').trim();
    if (saved.isNotEmpty) return saved;
    final gps = (_detectedGpsAddress ?? '').trim();
    if (gps.isNotEmpty) return gps;
    return '';
  }

  void setSelectedServiceLocation({
    required String address,
    double? latitude,
    double? longitude,
  }) {
    _selectedServiceAddress = address.trim();
    _selectedServiceLat = latitude;
    _selectedServiceLng = longitude;
    notifyListeners();
  }

  Future<CustomerLocationSnapshot> detectAndSuggestCustomerLocation({
    bool applyAsSelectedIfUnset = true,
  }) async {
    _isDetectingLocation = true;
    _locationAccessState = CustomerLocationState.loading;
    _locationStatusMessage = 'Detecting current location...';
    notifyListeners();

    final snapshot =
        await CustomerLocationService.resolveCurrentLocationWithAddress();

    _isDetectingLocation = false;
    _locationAccessState = snapshot.state;

    if (snapshot.hasCoordinates) {
      _detectedGpsLat = snapshot.latitude;
      _detectedGpsLng = snapshot.longitude;
      _detectedGpsAccuracy = snapshot.accuracyMeters;
      _detectedGpsAddress = snapshot.address?.formattedAddress ??
          '${snapshot.latitude!.toStringAsFixed(4)}, ${snapshot.longitude!.toStringAsFixed(4)}';
      _locationStatusMessage = snapshot.address != null
          ? 'Current location detected'
          : 'GPS coordinates acquired';

      final hasSelected = (_selectedServiceAddress ?? '').trim().isNotEmpty;
      final hasSaved = (_currentUserModel?.location ?? '').trim().isNotEmpty;
      if (applyAsSelectedIfUnset && !hasSelected && !hasSaved) {
        _selectedServiceAddress = _detectedGpsAddress;
        _selectedServiceLat = _detectedGpsLat;
        _selectedServiceLng = _detectedGpsLng;
      }
    } else {
      _locationStatusMessage = snapshot.message;
    }

    notifyListeners();
    return snapshot;
  }

  // Provider Specific State
  bool _isProviderRegistrationComplete = false;
  bool _isProviderOnline = false;
  bool _isGpsTrackingOn = false;
  double _providerEarnings = 350.00;
  int _completedJobsCount = 8;
  List<String> _providerSkills = ['AC Deep Cleaning', 'Premium Auto Detail', 'Brake Calibration'];
  
  bool get isProviderRegistrationComplete => _isProviderRegistrationComplete;
  bool get isProviderOnline => _isProviderOnline;
  bool get isGpsTrackingOn => _isGpsTrackingOn;
  double get providerEarnings => _providerEarnings;
  int get completedJobsCount => _completedJobsCount;
  List<String> get providerSkills => _providerSkills;
  
  void setProviderRegistrationComplete(bool isComplete) {
    _isProviderRegistrationComplete = isComplete;
    notifyListeners();
  }



  // Global Bookings List (populated dynamically from backend when authenticated)
  final List<Booking> _bookings = [];

  List<Booking> get bookings => _bookings;

  // Available Service Directory (defaults aligned with backend seed_data.py, refreshed from API)
  final List<ServiceCategory> categories = [
    ServiceCategory(
      id: 'home-appliances',
      name: 'Major Home Appliances Repair',
      iconName: 'ac_unit',
      description: 'Diagnostic repair of air conditioners, refrigerators, and washing machines.',
      isHome: true,
      items: [
        ServiceItem(id: 'ac-water-leakage', slug: 'ac-water-leakage', name: 'AC Water Leakage & Deep Coil Cleaning', basePrice: 499.0, duration: '60 mins', description: 'Drain pipe unblocking, indoor coil wash, and refrigerant pressure check.'),
        ServiceItem(id: 'washing-machine-repair', slug: 'washing-machine-repair', name: 'Washing Machine Repair', basePrice: 420.0, duration: '50 mins', description: 'Front/top load drum, inlet valve, drain pump, and spin motor diagnostic repair.'),
        ServiceItem(id: 'refrigerator-cooling-check', slug: 'refrigerator-cooling-check', name: 'Refrigerator Compressor & Cooling Triage', basePrice: 450.0, duration: '50 mins', description: 'Thermostat testing, defrost timer check, and compressor relay replacement.'),
      ],
    ),
    ServiceCategory(
      id: 'vehicle-breakdown',
      name: 'Vehicle Breakdown & Roadside Assistance',
      iconName: 'directions_car',
      description: 'On-demand emergency automobile mechanics, puncture repair, and jumpstart services.',
      isHome: false,
      items: [
        ServiceItem(id: 'car-puncture-repair', slug: 'car-puncture-repair', name: 'Car Tyre Puncture / Spare Swap', basePrice: 250.0, duration: '30 mins', description: 'On-site tubeless tyre puncture repair or wheel swap with spare tyre.'),
        ServiceItem(id: 'car-breakdown-assistance', slug: 'car-breakdown-assistance', name: 'Car Breakdown Assistance', basePrice: 550.0, duration: '45 mins', description: 'Emergency roadside towing triage, engine stall diagnostics, and emergency recovery.'),
        ServiceItem(id: 'two-wheeler-repair', slug: 'two-wheeler-repair', name: 'Two-Wheeler Repair', basePrice: 220.0, duration: '30 mins', description: 'On-spot scooter and motorcycle starting trouble, spark plug, chain, and puncture repair.'),
        ServiceItem(id: 'battery-jumpstart', slug: 'battery-jumpstart', name: 'Battery Jumpstart & Voltage Check', basePrice: 350.0, duration: '25 mins', description: 'Heavy-duty jumpstart cables, battery alternator voltage test, terminal cleaning.'),
        ServiceItem(id: 'brake-clutch-triage', slug: 'brake-clutch-triage', name: 'Brake & Clutch Diagnostic Triage', basePrice: 450.0, duration: '45 mins', description: 'Emergency roadside inspection of brake pads, fluid leakage, and clutch wire adjustment.'),
      ],
    ),
    ServiceCategory(
      id: 'electrical-services',
      name: 'Electrical & Wiring Services',
      iconName: 'bolt',
      description: 'Certified residential electricians for emergency power failure, switchgear, and rewiring.',
      isHome: true,
      items: [
        ServiceItem(id: 'ceiling-fan-repair', slug: 'ceiling-fan-repair', name: 'Ceiling Fan Repair & Capacitor Swap', basePrice: 200.0, duration: '35 mins', description: 'Winding inspection, bearing lubrication, and regulator/capacitor replacement.'),
        ServiceItem(id: 'electrical-repair', slug: 'electrical-repair', name: 'Electrical Repair & Wiring Check', basePrice: 280.0, duration: '40 mins', description: 'Residential switchboard repair, socket replacement, inverter wiring, and fault diagnostics.'),
        ServiceItem(id: 'short-circuit-triage', slug: 'short-circuit-triage', name: 'Short Circuit & Power Tripping Triage', basePrice: 300.0, duration: '40 mins', description: 'MCB trip troubleshooting, earth leakage detection, and burnt socket replacement.'),
      ],
    ),
    ServiceCategory(
      id: 'plumbing-services',
      name: 'Plumbing & Water Systems',
      iconName: 'plumbing',
      description: 'Expert plumbers for pipe bursts, bathroom leakage, tap replacements, and drainage.',
      isHome: true,
      items: [
        ServiceItem(id: 'pipe-leakage-fix', slug: 'pipe-leakage-fix', name: 'Emergency Pipe Burst / Leakage Fix', basePrice: 280.0, duration: '45 mins', description: 'Rapid sealing of PVC/CPVC water pipe bursts and joint replacement.'),
        ServiceItem(id: 'tap-valve-replacement', slug: 'tap-valve-replacement', name: 'Tap & Concealed Valve Replacement', basePrice: 220.0, duration: '30 mins', description: 'Spindle repair, mixer tap installation, and main control valve replacement.'),
      ],
    ),
  ];

  // Logic Functions
  void selectRole(UserRole role) {
    _currentRole = role;
    notifyListeners();
  }

  bool login(String email, String password, UserRole role) {
    if (email.isEmpty || password.isEmpty) return false;
    
    // Simulate generic validation
    _currentRole = role;
    _currentUserEmail = email;
    _currentUserName = email.split('@')[0].toUpperCase();
    
    if (role == UserRole.provider) {
      _currentUserName = "Alex Mercer"; // Service Person Name
    } else {
      if (_currentUserName == "CUSTOMER") _currentUserName = "John Doe";
    }

    notifyListeners();
    return true;
  }

  void logout() {
    _currentRole = UserRole.none;
    _currentUserEmail = null;
    _currentUserName = null;
    _currentUserModel = null;
    _isProviderOnline = false;
    _bookings.clear();
    notifyListeners();
  }

  // Provider actions
  void toggleProviderOnline() {
    _isProviderOnline = !_isProviderOnline;
    notifyListeners();
  }

  StreamSubscription<Position>? _providerLocationStream;

  void toggleGpsTracking() async {
    _isGpsTrackingOn = !_isGpsTrackingOn;
    notifyListeners();

    if (_isGpsTrackingOn) {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      _providerLocationStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
      ).listen((Position position) {
        // Local GPS stream retained; live WebSocket relay deferred to Phase-II Module 5
      });
    } else {
      _providerLocationStream?.cancel();
    }
  }

  void updateProviderSkills(List<String> newSkills) {
    _providerSkills = newSkills;
    notifyListeners();
  }

  /// Resolve matching backend service slug from an explicit slug or display name
  String resolveServiceSlug(String? explicitSlug, String serviceName) {
    if (explicitSlug != null && explicitSlug.trim().isNotEmpty) {
      return explicitSlug.trim().toLowerCase();
    }
    final lower = serviceName.toLowerCase();
    for (final cat in categories) {
      for (final item in cat.items) {
        if (item.name.toLowerCase() == lower ||
            item.slug.toLowerCase() == lower) {
          return item.slug;
        }
      }
    }
    if (lower.contains('puncture') || lower.contains('tyre')) return 'car-puncture-repair';
    if (lower.contains('breakdown')) return 'car-breakdown-assistance';
    if (lower.contains('two-wheeler') || lower.contains('bike') || lower.contains('scooter') || lower.contains('motor')) return 'two-wheeler-repair';
    if (lower.contains('jumpstart') || lower.contains('battery')) return 'battery-jumpstart';
    if (lower.contains('brake') || lower.contains('clutch')) return 'brake-clutch-triage';
    if (lower.contains('fan')) return 'ceiling-fan-repair';
    if (lower.contains('short circuit')) return 'short-circuit-triage';
    if (lower.contains('electric')) return 'electrical-repair';
    if (lower.contains('washing')) return 'washing-machine-repair';
    if (lower.contains('refrigerator') || lower.contains('fridge')) return 'refrigerator-cooling-check';
    if (lower.contains('ac ') || lower.startsWith('ac') || lower.contains('air cond')) return 'ac-water-leakage';
    if (lower.contains('pipe') || lower.contains('plumb')) return 'pipe-leakage-fix';
    if (lower.contains('tap') || lower.contains('valve')) return 'tap-valve-replacement';
    return lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
  }

  /// Synchronize active categories and items directly from backend database
  Future<void> fetchBackendCatalog() async {
    try {
      final rawCats = await ApiService().fetchServiceCategories();
      if (rawCats.isEmpty) return;
      final List<ServiceCategory> loaded = [];
      for (final c in rawCats) {
        final slug = (c['slug'] as String? ?? '').toLowerCase();
        final name = c['name'] as String? ?? 'Service Category';
        final desc = c['description'] as String? ?? '';
        final rawItems = (c['items'] as List?) ?? [];
        final items = rawItems.whereType<Map<String, dynamic>>().map((it) {
          return ServiceItem(
            id: (it['slug'] as String?) ?? it['id'].toString(),
            backendId: it['id'] as int?,
            slug: it['slug'] as String?,
            name: it['name'] as String? ?? 'Service',
            basePrice: double.tryParse(it['base_price'].toString()) ?? 250.0,
            duration: '${it['estimated_duration_minutes'] ?? 45} mins',
            description: it['description'] as String? ?? '',
          );
        }).toList();
        loaded.add(
          ServiceCategory(
            id: slug.isNotEmpty ? slug : c['id'].toString(),
            name: name,
            iconName: slug.contains('vehicle')
                ? 'directions_car'
                : (slug.contains('electrical')
                    ? 'bolt'
                    : (slug.contains('plumbing') ? 'plumbing' : 'ac_unit')),
            description: desc,
            items: items,
            isHome: !slug.contains('vehicle'),
          ),
        );
      }
      if (loaded.isNotEmpty) {
        categories
          ..clear()
          ..addAll(loaded);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AppState] Error loading backend service catalog: $e');
    }
  }

  // Booking actions
  Future<({Booking? booking, String? errorMessage})> createBooking({
    required String categoryName,
    required String serviceName,
    required double price,
    required String date,
    required String timeSlot,
    required String address,
    int? serviceItemId,
    String? serviceSlug,
    String bookingType = 'instant',
    String? scheduledTimeIso,
    double? latitude,
    double? longitude,
    String? problemDescription,
  }) async {
    final slug = resolveServiceSlug(serviceSlug, serviceName);

    double? lat = latitude ?? _selectedServiceLat ?? _detectedGpsLat;
    double? lng = longitude ?? _selectedServiceLng ?? _detectedGpsLng;
    if (lat == null || lng == null) {
      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
        ).timeout(const Duration(seconds: 2));
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (_) {}
    }
    final resolvedLat = lat ?? 0.0;
    final resolvedLng = lng ?? 0.0;

    final apiService = ApiService();
    final token = await apiService.getToken();

    if (token != null && token.isNotEmpty) {
      final result = await apiService.submitBookingDetailed(
        serviceItemId: serviceItemId,
        serviceSlug: slug,
        pickupAddress: address,
        latitude: resolvedLat,
        longitude: resolvedLng,
        problemDescription: problemDescription,
        bookingType: bookingType,
        scheduledTime: scheduledTimeIso,
        estimatedPrice: price,
      );

      if (!result.success || result.data == null) {
        return (
          booking: null,
          errorMessage: result.errorMessage ?? 'Could not create booking on server.',
        );
      }

      final created = _mapBackendBooking(result.data!);
      _bookings.removeWhere((b) => b.id == created.id);
      _bookings.insert(0, created);
      notifyListeners();
      return (booking: created, errorMessage: null);
    }

    // Fallback only when running unauthenticated offline smoke UI tests
    final fallbackId = 'FX-${1000 + _bookings.length + 1}';
    final localBooking = Booking(
      id: fallbackId,
      category: categoryName,
      serviceName: serviceName,
      price: price,
      date: date,
      timeSlot: timeSlot,
      address: address,
      customerName: _currentUserName ?? 'Valued Customer',
      status: BookingStatus.findingProvider,
      serviceSlug: slug,
      problemDescription: problemDescription,
    );
    _bookings.insert(0, localBooking);
    notifyListeners();
    return (booking: localBooking, errorMessage: null);
  }

  void acceptBooking(String bookingId) {
    final bookingIndex = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIndex != -1) {
      _bookings[bookingIndex].status = BookingStatus.providerAssigned;
      _bookings[bookingIndex].providerName = _currentUserName ?? "Alex Mercer";
      _bookings[bookingIndex].providerPhone = "+1 (555) 302-8841";
      _bookings[bookingIndex].providerRating = 4.95;
      notifyListeners();
    }
  }

  void advanceBookingStatus(String bookingId) {
    final bookingIndex = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIndex != -1) {
      final currentStatus = _bookings[bookingIndex].status;
      if (currentStatus == BookingStatus.providerAssigned) {
        _bookings[bookingIndex].status = BookingStatus.arrived;
      } else if (currentStatus == BookingStatus.arrived) {
        _bookings[bookingIndex].status = BookingStatus.inProgress;
      } else if (currentStatus == BookingStatus.inProgress) {
        _bookings[bookingIndex].status = BookingStatus.completed;
        // Credit the provider
        _providerEarnings += _bookings[bookingIndex].price;
        _completedJobsCount += 1;
      }
      notifyListeners();
    }
  }

  // SOS State
  bool _isSosActive = false;
  bool get isSosActive => _isSosActive;

  Future<void> triggerSos() async {
    _isSosActive = true;
    notifyListeners();

    final success = await _sosService.sendSosAlert(
      userEmail: _currentUserEmail ?? 'unknown_user',
      location: 'Current GPS Coordinates (Mocked)',
    );

    if (success) {
      // Keep it active or handle success logic
    } else {
      _isSosActive = false; // revert if failed
      notifyListeners();
    }
  }

  void cancelSos() {
    _isSosActive = false;
    notifyListeners();
  }

  Booking _mapBackendBooking(Map<String, dynamic> item) {
    final sItem = item['service_item'] as Map<String, dynamic>?;
    final serviceName =
        (item['service_name'] as String?) ??
        (sItem?['name'] as String?) ??
        'On-Demand Service';
    final categoryName =
        (item['category_name'] as String?) ??
        (sItem?['category'] is Map ? (sItem!['category']['name'] as String?) : null) ??
        'Service';
    final price = double.tryParse(
          (item['final_price'] ?? item['estimated_price'] ?? 250.0).toString(),
        ) ??
        250.0;

    BookingStatus bStatus = BookingStatus.findingProvider;
    final statusStr = (item['status'] as String? ?? 'requested').toLowerCase();
    if (statusStr == 'assigned' ||
        statusStr == 'accepted' ||
        statusStr == 'on_the_way') {
      bStatus = BookingStatus.providerAssigned;
    } else if (statusStr == 'arrived') {
      bStatus = BookingStatus.arrived;
    } else if (statusStr == 'in_progress') {
      bStatus = BookingStatus.inProgress;
    } else if (statusStr == 'completed') {
      bStatus = BookingStatus.completed;
    } else if (statusStr == 'cancelled' || statusStr == 'rejected') {
      bStatus = BookingStatus.cancelled;
    }

    final dateRaw = item['scheduled_time'] ?? item['created_at'];
    final dateStr =
        dateRaw != null && dateRaw.toString().length >= 10
            ? dateRaw.toString().substring(0, 10)
            : 'Today';

    return Booking(
      id: (item['booking_reference'] as String?) ?? 'BK-${item['id']}',
      category: categoryName,
      serviceName: serviceName,
      price: price,
      date: dateStr,
      timeSlot: (item['booking_type'] as String?)?.toUpperCase() ?? 'INSTANT',
      address: (item['pickup_address'] as String?) ?? 'Customer Location',
      customerName:
          (item['customer_name'] as String?) ?? (_currentUserName ?? 'Valued Customer'),
      status: bStatus,
      providerId: item['assigned_provider_id']?.toString(),
      providerName: item['assigned_provider_name'] as String?,
      providerPhone: item['assigned_provider_phone'] as String?,
      providerRating: item['assigned_provider_rating'] != null
          ? double.tryParse(item['assigned_provider_rating'].toString())
          : null,
      serviceSlug: sItem?['slug'] as String?,
      problemDescription: item['problem_description'] as String?,
    );
  }

  /// Synchronize single booking detail from backend
  Future<Booking?> refreshBookingById(String bookingIdOrRef) async {
    try {
      final token = await ApiService().getToken();
      if (token == null || token.isEmpty) {
        final idx = _bookings.indexWhere((b) => b.id == bookingIdOrRef);
        return idx != -1 ? _bookings[idx] : null;
      }
      final detail = await ApiService().fetchBookingDetail(bookingIdOrRef);
      if (detail != null) {
        final updated = _mapBackendBooking(detail);
        final idx = _bookings.indexWhere((b) => b.id == updated.id);
        if (idx != -1) {
          _bookings[idx] = updated;
        } else {
          _bookings.insert(0, updated);
        }
        notifyListeners();
        return updated;
      }
    } catch (e) {
      debugPrint('[AppState] Error refreshing booking detail: $e');
    }
    return null;
  }

  /// Synchronize customer bookings with the FIXORA Backend REST API
  Future<void> fetchBackendBookings() async {
    try {
      final apiService = ApiService();
      final token = await apiService.getToken();
      if (token == null || token.isEmpty) return;

      final rawList = await apiService.fetchCustomerBookings();
      final List<Booking> remoteBookings =
          rawList.map(_mapBackendBooking).toList();
      _bookings
        ..clear()
        ..addAll(remoteBookings);
      notifyListeners();
    } catch (e) {
      debugPrint('[AppState] Error synchronizing backend bookings: $e');
    }
  }

  /// Cancel a booking on the FIXORA Backend
  Future<bool> cancelBookingOnBackend(String bookingRef) async {
    try {
      final success = await ApiService().cancelBooking(bookingRef);
      if (success) {
        final idx = _bookings.indexWhere((b) => b.id == bookingRef);
        if (idx != -1) {
          _bookings[idx].status = BookingStatus.cancelled;
          notifyListeners();
        }
        return true;
      }
    } catch (e) {
      debugPrint('[AppState] Error cancelling backend booking: $e');
    }
    return false;
  }
}
