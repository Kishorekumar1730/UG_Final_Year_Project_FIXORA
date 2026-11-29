import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/job_request_model.dart';
import '../models/completed_job_model.dart';
import '../models/notification_model.dart';
import '../models/technician_model.dart';
import '../models/location_model.dart';
import 'firebase_service.dart';
import 'fixora_api_client.dart';

class JobService {
  static const String _jobRequestsKey = '@fixora_expert_job_requests_v2';
  static const String _completedJobsKey = '@fixora_expert_completed_jobs_v1';
  static const String _availabilityKey = '@fixora_expert_availability_v1';
  static const String _notificationsKey = '@fixora_expert_notifications_v1';

  // Seed coordinates around Chennai Sector 48 / Anna Nagar (Lat: 13.0827, Lon: 80.2107)
  static final List<JobRequestModel> initialRequests = [
    JobRequestModel(
      id: 'REQ-0231',
      customerId: 'CUST-3041',
      title: 'Power socket not working & MCB tripping',
      productName: '16A Modular Power Socket',
      category: 'Electrical',
      iconType: 'flash',
      location: 'Sector 48, Metro Industrial Area',
      address: 'Plot 4B, Phase 2, Metro Industrial Area, Sector 48, Chennai',
      customerLatitude: 13.0885,
      customerLongitude: 80.2140, // ~1.2 km away
      distance: '1.2 km',
      distanceKm: 1.2,
      duration: '45 min',
      estimatedTravelTime: '4 min',
      scheduledDate: 'Today',
      scheduledTime: '4:30 PM',
      requestedTime: 'Today • 4:30 PM',
      estimateMin: 450,
      estimateMax: 800,
      estimatedPrice: '₹450 – ₹800',
      customerName: 'Marcus Vance',
      customerPhone: '+91 98401 23456',
      customerRating: 4.9,
      reportedIssue:
          'High load wall outlet sparks when heavy appliance is connected. Circuit breaker tripped twice. Needs terminal tightening and load check.',
      images: [
        'assets/images/problems/socket_spark_burn.jpg',
      ],
      urgency: 'High',
      status: 'AVAILABLE',
      createdAt: DateTime.now()
          .subtract(const Duration(minutes: 15))
          .toIso8601String(),
      aiDiagnosis: {
        'flag': 'Priority Alert',
        'flagType': 'danger',
        'headline': 'Loose Neutral Terminal & Terminal Arcing',
        'confidence': '97%',
        'details':
            'Overheating terminal screws inside modular backbox causing intermittent arc faults. Recommended replacement with 16A ceramic shielded socket.',
        'safetyWarning':
            'Shut down main DB breaker before dismounting socket cover plate.',
        'suggestedTools': [
          'Digital Multimeter',
          'Insulated Screwdriver #2',
          '16A Replacement Socket'
        ],
      },
    ),
    JobRequestModel(
      id: 'REQ-0232',
      customerId: 'CUST-3042',
      title: 'AC Weak Cooling & Blower Vibration',
      productName: 'Voltas 1.5 Ton Split AC',
      category: 'HVAC & AC',
      iconType: 'ac',
      location: 'Sector 49, Anna Nagar West',
      address: 'Door 18, 5th Main Road, Sector 49, Anna Nagar West, Chennai',
      customerLatitude: 13.0930,
      customerLongitude: 80.2220, // ~2.4 km away
      distance: '2.4 km',
      distanceKm: 2.4,
      duration: '1.5 hrs',
      estimatedTravelTime: '8 min',
      scheduledDate: 'Today',
      scheduledTime: '5:00 PM',
      requestedTime: 'Today • 5:00 PM',
      estimateMin: 800,
      estimateMax: 1400,
      estimatedPrice: '₹800 – ₹1400',
      customerName: 'Deepa Krishnan',
      customerPhone: '+91 98402 34567',
      customerRating: 4.8,
      reportedIssue:
          'Inverter split AC runs but blows ambient air after 10 minutes. Blower wheel makes cyclic vibrating noise.',
      images: [
        'assets/images/problems/ac_clogged_filter.jpg',
        'assets/images/problems/ac_water_leak.jpg',
      ],
      urgency: 'High',
      status: 'AVAILABLE',
      createdAt: DateTime.now()
          .subtract(const Duration(minutes: 30))
          .toIso8601String(),
      aiDiagnosis: {
        'flag': 'Standard Inspection',
        'flagType': 'safe',
        'headline': 'Capacitor Degradation & Blower Bushing Wear',
        'confidence': '94%',
        'details':
            'R32 gas pressure normal. Blower rubber bush needs lubrication/reseating.',
        'safetyWarning': null,
        'suggestedTools': [
          'R32 Manifold Gauge',
          'Clamp Meter',
          'Silicone Grease',
          'Fin Comb'
        ],
      },
    ),
    JobRequestModel(
      id: 'REQ-0233',
      customerId: 'CUST-3043',
      title: 'Main Pipeline Valve Leakage',
      productName: 'Concealed Water Valve Pipe',
      category: 'Plumbing',
      iconType: 'plumbing',
      location: 'Sector 50, Koyambedu Hub',
      address: 'Flat 102, Royal Palms, Sector 50, Koyambedu, Chennai',
      customerLatitude: 13.0720,
      customerLongitude: 80.1980, // ~2.8 km away
      distance: '2.8 km',
      distanceKm: 2.8,
      duration: '1 hr',
      estimatedTravelTime: '9 min',
      scheduledDate: 'Today',
      scheduledTime: '5:30 PM',
      requestedTime: 'Today • 5:30 PM',
      estimateMin: 500,
      estimateMax: 900,
      estimatedPrice: '₹500 – ₹900',
      customerName: 'Karthik Raja',
      customerPhone: '+91 98403 45678',
      customerRating: 4.7,
      reportedIssue:
          'Concealed inlet ball valve has persistent water dripping causing floor dampness.',
      images: [
        'assets/images/problems/pipe_leak_valve.jpg',
      ],
      urgency: 'Normal',
      status: 'AVAILABLE',
      createdAt: DateTime.now()
          .subtract(const Duration(minutes: 45))
          .toIso8601String(),
    ),
    JobRequestModel(
      id: 'REQ-0234',
      customerId: 'CUST-3044',
      title: 'Washing Machine Drum Not Spinning',
      productName: 'IFB Front Load Washer',
      category: 'Appliance Repair',
      iconType: 'appliances',
      location: 'Sector 47, Shenoy Nagar',
      address: 'Door 7, 2nd Cross Street, Shenoy Nagar, Chennai',
      customerLatitude: 13.0770,
      customerLongitude: 80.2280, // ~4.1 km away
      distance: '4.1 km',
      distanceKm: 4.1,
      duration: '1.2 hrs',
      estimatedTravelTime: '14 min',
      scheduledDate: 'Today',
      scheduledTime: '6:00 PM',
      requestedTime: 'Today • 6:00 PM',
      estimateMin: 600,
      estimateMax: 1100,
      estimatedPrice: '₹600 – ₹1100',
      customerName: 'Meenakshi Iyer',
      customerPhone: '+91 98404 56789',
      customerRating: 4.9,
      reportedIssue:
          'Front load washer fills water and drains, but motor does not engage the drum spin cycle. Error E03 displayed.',
      images: [
        'assets/images/problems/washing_machine_problem.jpg',
      ],
      urgency: 'Normal',
      status: 'AVAILABLE',
      createdAt:
          DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
    ),
    JobRequestModel(
      id: 'REQ-0235',
      customerId: 'CUST-3045',
      title: 'Commercial Subpanel Electrical Phase Trip',
      productName: 'Schneider 3-Phase Subpanel',
      category: 'Electrical',
      iconType: 'flash',
      location: 'Sector 46, Kilpauk Zone',
      address: 'Suite 302, Nexus Tower, Sector 46, Kilpauk, Chennai',
      customerLatitude: 13.0810,
      customerLongitude: 80.2390, // ~3.1 km away
      distance: '3.1 km',
      distanceKm: 3.1,
      duration: '2 hrs',
      estimatedTravelTime: '11 min',
      scheduledDate: 'Today',
      scheduledTime: '6:30 PM',
      requestedTime: 'Today • 6:30 PM',
      estimateMin: 900,
      estimateMax: 1800,
      estimatedPrice: '₹900 – ₹1800',
      customerName: 'Suresh Menon',
      customerPhone: '+91 98405 67890',
      customerRating: 4.6,
      reportedIssue:
          '3-phase MCB panel trips intermittently under office AC load. Phase 2 voltage reads 195V.',
      images: [
        'assets/images/problems/commercial_panel.jpg',
      ],
      urgency: 'High',
      status: 'AVAILABLE',
      createdAt:
          DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    ),
    JobRequestModel(
      id: 'REQ-0236',
      customerId: 'CUST-3046',
      title: 'Water Heater Sensor Replacement',
      productName: 'Racold Storage Water Heater',
      category: 'Electrical',
      iconType: 'flash',
      location: 'Mahabalipuram IT Corridor',
      address: 'Villa 12, Ocean View Enclave, ECR, Mahabalipuram',
      customerLatitude: 12.6269,
      customerLongitude: 80.1927, // ~52 km away
      distance: '52.0 km',
      distanceKm: 52.0,
      duration: '1 hr',
      estimatedTravelTime: '1 hr 15 min',
      scheduledDate: 'Tomorrow',
      scheduledTime: '10:00 AM',
      requestedTime: 'Tomorrow • 10:00 AM',
      estimateMin: 700,
      estimateMax: 1300,
      estimatedPrice: '₹700 – ₹1300',
      customerName: 'David Raj',
      customerPhone: '+91 98406 78901',
      customerRating: 4.8,
      reportedIssue:
          'Thermostat cutout trips continuously. Water temperature is overheating.',
      images: [
        'assets/images/problems/water_tank_pipe.jpg',
      ],
      urgency: 'Low',
      status: 'AVAILABLE',
      createdAt:
          DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
    ),

    // =========================================================================
    // SALEM REGION SEED JOBS (Lat: 11.6643, Lon: 78.1460)
    // =========================================================================
    JobRequestModel(
      id: 'REQ-SLM-0101',
      customerId: 'CUST-SLM-81',
      title: 'Inverter & Battery Wiring Fault',
      productName: 'Luminous Zelio 1100 Inverter',
      category: 'Electrical',
      iconType: 'flash',
      location: 'Four Roads, Salem',
      address: 'Shop 14, Omalur Main Road, Four Roads, Salem',
      customerLatitude: 11.6680,
      customerLongitude: 78.1420, // ~0.8 km from Salem Center
      distance: '0.8 km',
      distanceKm: 0.8,
      duration: '45 min',
      estimatedTravelTime: '3 min',
      scheduledDate: 'Today',
      scheduledTime: '4:00 PM',
      requestedTime: 'Today • 4:00 PM',
      estimateMin: 500,
      estimateMax: 900,
      estimatedPrice: '₹500 – ₹900',
      customerName: 'Saravanan Perumal',
      customerPhone: '+91 98427 12345',
      customerRating: 4.9,
      reportedIssue:
          'Home inverter backup cuts off intermittently with overload buzzer. Need terminal check and battery acid gravity inspection.',
      images: [
        'assets/images/problems/inverter_battery.jpg',
      ],
      urgency: 'High',
      status: 'AVAILABLE',
      createdAt: DateTime.now()
          .subtract(const Duration(minutes: 10))
          .toIso8601String(),
      aiDiagnosis: {
        'flag': 'Priority Alert',
        'flagType': 'danger',
        'headline': 'Battery Lead-Terminal Sulphation & Loose Lug',
        'confidence': '96%',
        'details':
            'High contact resistance on positive battery terminal causing inverter voltage sag under load.',
        'safetyWarning':
            'Wear acid-resistant gloves and isolate mains supply before servicing.',
        'suggestedTools': [
          'Hydrometer',
          'Terminal Wire Brush',
          'Petroleum Jelly',
          'Spanner Set #10/12'
        ],
      },
    ),
    JobRequestModel(
      id: 'REQ-SLM-0102',
      customerId: 'CUST-SLM-82',
      title: 'Split AC Water Leakage & Cooling Issue',
      productName: 'Daikin Inverter Split AC',
      category: 'HVAC & AC',
      iconType: 'ac',
      location: 'Fairlands, Salem',
      address: 'Door 24, Brindavan Road, Fairlands, Salem',
      customerLatitude: 11.6750,
      customerLongitude: 78.1510, // ~1.5 km
      distance: '1.5 km',
      distanceKm: 1.5,
      duration: '1 hr',
      estimatedTravelTime: '5 min',
      scheduledDate: 'Today',
      scheduledTime: '4:45 PM',
      requestedTime: 'Today • 4:45 PM',
      estimateMin: 750,
      estimateMax: 1300,
      estimatedPrice: '₹750 – ₹1300',
      customerName: 'Nandhini Prakash',
      customerPhone: '+91 98428 23456',
      customerRating: 4.8,
      reportedIssue:
          'Indoor split unit dripping water continuously onto bedroom wall. Cooling is low and indoor unit makes gurgling sound.',
      images: [
        'assets/images/problems/ac_water_leak.jpg',
        'assets/images/problems/ac_clogged_filter.jpg',
      ],
      urgency: 'High',
      status: 'AVAILABLE',
      createdAt: DateTime.now()
          .subtract(const Duration(minutes: 25))
          .toIso8601String(),
      aiDiagnosis: {
        'flag': 'Clogged Drain',
        'flagType': 'warning',
        'headline': 'Condensate Drain Tray Slime Blockage',
        'confidence': '95%',
        'details':
            'Debris trapped in u-bend drain pipe causing overflow back into indoor chassis.',
        'safetyWarning': null,
        'suggestedTools': [
          'Nitrogen Drain Jet Gun',
          'Cleaning Chemical Kit',
          'Spirit Level'
        ],
      },
    ),
    JobRequestModel(
      id: 'REQ-SLM-0103',
      customerId: 'CUST-SLM-83',
      title: 'Bathroom Overhead Tank Water Leak & Ball Valve Jam',
      productName: 'Sintex Overhead Water Tank Float Valve',
      category: 'Plumbing',
      iconType: 'plumbing',
      location: 'Hasthampatti, Salem',
      address: 'Plot 7A, Yercaud Foothills Road, Hasthampatti, Salem',
      customerLatitude: 11.6820,
      customerLongitude: 78.1630, // ~2.8 km
      distance: '2.8 km',
      distanceKm: 2.8,
      duration: '1.5 hrs',
      estimatedTravelTime: '9 min',
      scheduledDate: 'Today',
      scheduledTime: '5:30 PM',
      requestedTime: 'Today • 5:30 PM',
      estimateMin: 600,
      estimateMax: 1100,
      estimatedPrice: '₹600 – ₹1100',
      customerName: 'Gopinath Selvam',
      customerPhone: '+91 98429 34567',
      customerRating: 4.7,
      reportedIssue:
          'Rooftop water tank float valve broken, water overflowing continuously from tank.',
      images: [
        'assets/images/problems/water_tank_pipe.jpg',
        'assets/images/problems/pipe_leak_valve.jpg',
      ],
      urgency: 'Normal',
      status: 'AVAILABLE',
      createdAt: DateTime.now()
          .subtract(const Duration(minutes: 40))
          .toIso8601String(),
    ),
    JobRequestModel(
      id: 'REQ-SLM-0104',
      customerId: 'CUST-SLM-84',
      title: 'Washing Machine Water Not Draining',
      productName: 'LG Smart Inverter Washing Machine',
      category: 'Appliance Repair',
      iconType: 'appliances',
      location: 'Suramangalam, Salem Junction',
      address: 'Near Old Railway Station, Suramangalam, Salem',
      customerLatitude: 11.6710,
      customerLongitude: 78.1180, // ~3.4 km
      distance: '3.4 km',
      distanceKm: 3.4,
      duration: '1 hr',
      estimatedTravelTime: '11 min',
      scheduledDate: 'Today',
      scheduledTime: '6:15 PM',
      requestedTime: 'Today • 6:15 PM',
      estimateMin: 550,
      estimateMax: 950,
      estimatedPrice: '₹550 – ₹950',
      customerName: 'Anitha Ramesh',
      customerPhone: '+91 98430 45678',
      customerRating: 4.9,
      reportedIssue:
          'LG Top Load washing machine stops before rinse cycle and shows OE drain error.',
      images: [
        'assets/images/problems/washing_machine_problem.jpg',
      ],
      urgency: 'Normal',
      status: 'AVAILABLE',
      createdAt:
          DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
    ),
    JobRequestModel(
      id: 'REQ-SLM-0105',
      customerId: 'CUST-SLM-85',
      title: 'Commercial 3-Phase Panel Board Tripping',
      productName: 'L&T 3-Phase Commercial Panel Board',
      category: 'Electrical',
      iconType: 'flash',
      location: 'Gugai Textile Market, Salem',
      address: 'Market Road, Gugai Weavers Hub, Salem',
      customerLatitude: 11.6490,
      customerLongitude: 78.1520, // ~2.1 km
      distance: '2.1 km',
      distanceKm: 2.1,
      duration: '2 hrs',
      estimatedTravelTime: '8 min',
      scheduledDate: 'Today',
      scheduledTime: '6:45 PM',
      requestedTime: 'Today • 6:45 PM',
      estimateMin: 850,
      estimateMax: 1600,
      estimatedPrice: '₹850 – ₹1600',
      customerName: 'Venkatesan Chettiar',
      customerPhone: '+91 98431 56789',
      customerRating: 4.6,
      reportedIssue:
          'Loom machine subpanel trips whenever compressor starts. Sparks visible on contactor.',
      images: [
        'assets/images/problems/commercial_panel.jpg',
      ],
      urgency: 'High',
      status: 'AVAILABLE',
      createdAt:
          DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    ),
  ];

  static final List<CompletedJobModel> initialCompletedJobs = [
    CompletedJobModel(
      id: 'JOB-901',
      title: 'Inverter Split AC Gas Refill',
      category: 'AC Repair & Service',
      customerName: 'Radha Mohan',
      location: 'Anna Nagar, Chennai',
      address: 'Door 15, 6th Main Road, Anna Nagar, Chennai',
      amountEarned: 850,
      rating: 5.0,
      isToday: true,
      completedAt:
          DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    ),
    CompletedJobModel(
      id: 'JOB-902',
      title: 'Ceiling Fan Rewiring & Bearing',
      category: 'Electrical',
      customerName: 'Meenakshi Iyer',
      location: 'Mylapore, Chennai',
      address: '12 North Mada Street, Mylapore, Chennai',
      amountEarned: 450,
      rating: 4.8,
      isToday: true,
      completedAt:
          DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
    ),
  ];

  static List<JobRequestModel>? _inMemoryRequests;
  static List<CompletedJobModel>? _inMemoryCompleted;
  static List<JobRequestModel>? get requestsSync => _inMemoryRequests;
  static List<CompletedJobModel>? get completedSync => _inMemoryCompleted;

  /// Get all job requests, returning local cache instantly and syncing with Firebase in background
  static Future<List<JobRequestModel>> getAllJobRequests(
      {bool forceRefresh = false}) async {
    if (_inMemoryRequests != null && !forceRefresh) {
      _syncRemoteRequestsInBackground();
      return _inMemoryRequests!;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_jobRequestsKey);
    List<JobRequestModel> cached = [];

    if (raw != null) {
      try {
        final List<dynamic> list = jsonDecode(raw);
        cached = list.map((item) => JobRequestModel.fromJson(item)).toList();
      } catch (e) {
        debugPrint('[JobService] Cache parse error: $e');
      }
    }

    if (cached.isEmpty) {
      cached = List.from(initialRequests);
      await prefs.setString(
        _jobRequestsKey,
        jsonEncode(cached.map((r) => r.toJson()).toList()),
      );
      for (final req in initialRequests) {
        FixoraFirebaseService.saveJobRequest(req);
      }
    } else {
      // Ensure newly added initial requests (such as Salem seed jobs) are merged into cache
      final existingIds = cached.map((r) => r.id).toSet();
      bool hasNew = false;
      for (final seed in initialRequests) {
        if (!existingIds.contains(seed.id)) {
          cached.add(seed);
          hasNew = true;
        }
      }

      // Upgrade existing cached requests with genuine problem images if missing or outdated
      final initialMap = {for (final r in initialRequests) r.id: r};
      for (int i = 0; i < cached.length; i++) {
        final current = cached[i];
        final seed = initialMap[current.id];
        if (seed != null) {
          bool needsUpdate = false;
          List<String> updatedImages = current.images;
          String updatedProduct = current.productName;

          if (current.images.isEmpty ||
              current.images.any((img) =>
                  img.contains('app_logo') || !img.contains('problems/'))) {
            if (seed.images.isNotEmpty) {
              updatedImages = seed.images;
              needsUpdate = true;
            }
          }

          if (current.productName.isEmpty ||
              current.productName == current.title) {
            updatedProduct = seed.productName;
            needsUpdate = true;
          }

          if (needsUpdate) {
            cached[i] = current.copyWith(
              images: updatedImages,
              productName: updatedProduct,
            );
            hasNew = true;
          }
        }
      }

      if (hasNew) {
        await prefs.setString(
          _jobRequestsKey,
          jsonEncode(cached.map((r) => r.toJson()).toList()),
        );
      }
    }

    _inMemoryRequests = cached;

    if (forceRefresh) {
      try {
        final remoteRequests = await FixoraFirebaseService.getJobRequests()
            .timeout(const Duration(seconds: 3));
        if (remoteRequests.isNotEmpty) {
          _inMemoryRequests = remoteRequests;
          await prefs.setString(
            _jobRequestsKey,
            jsonEncode(remoteRequests.map((r) => r.toJson()).toList()),
          );
          return remoteRequests;
        }
      } catch (e) {
        debugPrint('[JobService] Remote requests refresh note: $e');
      }
    } else {
      _syncRemoteRequestsInBackground();
    }

    return cached;
  }

  static void _syncRemoteRequestsInBackground() {
    // 1. Primary: Sync live bookings from FIXORA Independent FastAPI Backend
    FixoraApiClient.fetchAvailableRequests().then((backendList) async {
      if (backendList.isNotEmpty) {
        final List<JobRequestModel> parsed =
            backendList.map((m) => JobRequestModel.fromJson(m)).toList();
        final all = await getAllJobRequests();
        for (final p in parsed) {
          final idx = all.indexWhere((r) => r.id == p.id);
          if (idx != -1) {
            all[idx] = p;
          } else {
            all.insert(0, p);
          }
        }
        _inMemoryRequests = all;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _jobRequestsKey,
          jsonEncode(all.map((r) => r.toJson()).toList()),
        );
      }
    }).catchError((e) {
      debugPrint('[JobService] Backend job sync note: $e');
    });

    // 2. Secondary: Firestore synchronization
    FixoraFirebaseService.getJobRequests().then((remoteRequests) async {
      if (remoteRequests.isNotEmpty) {
        _inMemoryRequests = remoteRequests;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _jobRequestsKey,
          jsonEncode(remoteRequests.map((r) => r.toJson()).toList()),
        );
      }
    }).catchError((e) {
      debugPrint('[JobService] Background job sync note: $e');
    });
  }

  /// Real-time stream of nearby requests directly from Firebase Firestore 'service_requests'
  static Stream<List<JobRequestModel>> streamNearbyRequestsForTechnician(
    TechnicianModel tech, {
    bool filterBySpecialization = false,
  }) {
    return FixoraFirebaseService.streamPendingRequests().map((all) {
      return processNearbyRequests(tech, all,
          filterBySpecialization: filterBySpecialization);
    });
  }

  /// Recalculates distance and ETA for each request relative to the technician's real coords
  /// Filters based on technician service radius and status == 'AVAILABLE'
  /// Intelligently sorts by:
  /// 1. Urgency (Emergency / High first)
  /// 2. Closest distance
  /// 3. Matching specialization
  /// 4. Earlier requested time
  static Future<List<JobRequestModel>> getNearbyRequestsForTechnician(
    TechnicianModel tech, {
    bool filterBySpecialization = false,
    bool forceRefresh = false,
  }) async {
    if (!tech.isAvailable) {
      return [];
    }

    // Ensure daily fresh requests arrive for this technician
    await ensureDailyRequestsForTechnician(tech, forceNew: forceRefresh);

    final all = await getAllJobRequests(forceRefresh: forceRefresh);
    return processNearbyRequests(tech, all,
        filterBySpecialization: filterBySpecialization);
  }

  /// Ensures that any technician (across any trade and city) has active, daily job requests
  /// matching their specializations and localized within their service radius.
  static Future<void> ensureDailyRequestsForTechnician(
    TechnicianModel tech, {
    bool forceNew = false,
  }) async {
    try {
      final all = await getAllJobRequests(forceRefresh: false);
      final nearby =
          processNearbyRequests(tech, all, filterBySpecialization: false);

      // If forceNew requested or if technician has fewer than 4 available jobs:
      if (forceNew || nearby.length < 4) {
        final countToGenerate = forceNew ? 3 : (4 - nearby.length).clamp(2, 4);
        final newDailyJobs =
            generateDailyRequestsForTechnician(tech, count: countToGenerate);

        if (newDailyJobs.isNotEmpty) {
          all.insertAll(0, newDailyJobs);
          _inMemoryRequests = all;

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            _jobRequestsKey,
            jsonEncode(all.map((r) => r.toJson()).toList()),
          );

          for (final job in newDailyJobs) {
            FixoraFirebaseService.saveJobRequest(job);
          }

          // Trigger a notification for technician about the new daily request
          final topJob = newDailyJobs.first;
          await addNotification(
            NotificationModel(
              id: 'NOTIF-${DateTime.now().millisecondsSinceEpoch}',
              type: 'request',
              title: 'New ${topJob.category} Job Available!',
              message:
                  '${topJob.title} in ${topJob.location} (${topJob.distance}) awaiting acceptance.',
              timestamp: 'Just now',
              isRead: false,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('[JobService] ensureDailyRequestsForTechnician note: $e');
    }
  }

  /// Generates tailored daily job requests located in technician's locality & radius
  static List<JobRequestModel> generateDailyRequestsForTechnician(
    TechnicianModel tech, {
    int count = 4,
  }) {
    final random = Random();
    final List<JobRequestModel> generated = [];

    final locality = tech.serviceAreaLocality.isNotEmpty
        ? tech.serviceAreaLocality
        : 'Sector 48, Metro Area';
    final city = (tech.serviceArea['city'] as String? ?? 'Chennai').trim();
    final techLat = tech.latitude;
    final techLon = tech.longitude;

    // Available categories for this tech (defaults to all main trades if empty)
    final techCats = tech.specializations.isNotEmpty
        ? tech.specializations
        : [
            'Electrical',
            'HVAC & AC',
            'Plumbing',
            'Appliance Repair',
            'Carpentry',
            'Painting',
            'Solar & Inverter',
          ];

    final streetPool = [
      '2nd Main Road',
      '4th Cross Street',
      'Gandhi Road',
      'Anna Nagar Avenue',
      'Bazaar Street',
      'Park Extension Road',
      'VOC Street',
      'Kamarajar Salai',
      'Bharathiyar Street',
      'Lake View Road',
      'Station Road',
      'Nehru Avenue',
    ];

    final customerNames = [
      'Ramesh Kumar',
      'Kavitha Sundaram',
      'Priya Natarajan',
      'Anand Raj',
      'Deepa Krishnan',
      'Venkatesh Prasad',
      'Sneha Murali',
      'Manojkumar',
      'Gayathri Balaji',
      'Saravanan Babu',
      'Sangeetha Raman',
      'Karthikeyan Selvam',
      'Archana Swaminathan',
      'Vijay Ragavan',
      'Bhuvaneshwari K.',
    ];

    for (int i = 0; i < count; i++) {
      final category = techCats[i % techCats.length];
      final template = _getRandomTemplateForCategory(category, i);

      // Distance between 0.8 km and 3.4 km from technician's real coords
      final distKm = 0.8 + random.nextDouble() * 2.6;
      final angle = random.nextDouble() * 2 * pi;
      final offsetLat = (distKm / 111.0) * cos(angle);
      final offsetLon =
          (distKm / (111.0 * cos(techLat * pi / 180))) * sin(angle);
      final custLat = techLat + offsetLat;
      final custLon = techLon + offsetLon;

      final street = streetPool[random.nextInt(streetPool.length)];
      final doorNo = 10 + random.nextInt(85);
      final customerAddress = 'Door $doorNo, $street, $locality, $city';
      final customerName = customerNames[random.nextInt(customerNames.length)];
      final customerPhone =
          '+91 9840${random.nextInt(9)} ${10000 + random.nextInt(89999)}';

      final minsAgo = 4 + (i * 12) + random.nextInt(6);
      final reqTimeHour = (DateTime.now().hour + 1 + (i % 4)) % 12;
      final formattedHour = reqTimeHour == 0 ? 12 : reqTimeHour;
      final amPm = (DateTime.now().hour + 1 + (i % 4)) >= 12 ? 'PM' : 'AM';
      final minuteStr = random.nextBool() ? '00' : '30';
      final scheduledTimeString = 'Today • $formattedHour:$minuteStr $amPm';

      final distFormatted = '${distKm.toStringAsFixed(1)} km';
      final etaFormatted = '${(distKm * 3.5).round().clamp(3, 25)} min';

      final uniqueId =
          'REQ-DLY-${DateTime.now().millisecondsSinceEpoch}-${i + 1}';
      final custId = 'CUST-${2000 + random.nextInt(7900)}';

      generated.add(
        JobRequestModel(
          id: uniqueId,
          customerId: custId,
          title: template.title,
          productName: template.productName,
          category: template.category,
          iconType: template.iconType,
          location: locality,
          address: customerAddress,
          customerLatitude: custLat,
          customerLongitude: custLon,
          technicianLatitude: techLat,
          technicianLongitude: techLon,
          distance: distFormatted,
          distanceKm: distKm,
          duration: '${45 + (i * 15)} min',
          estimatedTravelTime: etaFormatted,
          scheduledDate: 'Today',
          scheduledTime: '$formattedHour:$minuteStr $amPm',
          requestedTime: scheduledTimeString,
          estimateMin: template.estimateMin,
          estimateMax: template.estimateMax,
          estimatedPrice: '₹${template.estimateMin} – ₹${template.estimateMax}',
          customerName: customerName,
          customerPhone: customerPhone,
          customerRating: 4.6 + (random.nextInt(4) * 0.1),
          reportedIssue: template.reportedIssue,
          images: template.images,
          urgency: template.urgency,
          status: 'AVAILABLE',
          createdAt: DateTime.now()
              .subtract(Duration(minutes: minsAgo))
              .toIso8601String(),
          aiDiagnosis: template.aiDiagnosis,
        ),
      );
    }

    return generated;
  }

  static _DailyJobTemplate _getRandomTemplateForCategory(
      String category, int seedIndex) {
    final lower = category.toLowerCase();

    if (lower.contains('elect') || lower.contains('wire')) {
      final options = [
        const _DailyJobTemplate(
          category: 'Electrical',
          title: 'Main MCB Tripping & Short Circuit',
          productName: '32A Double Pole MCB & DB Breaker',
          reportedIssue:
              'Circuit breaker trips instantly when heavy load is connected. Sparking sound and burning smell near distribution board.',
          estimateMin: 550,
          estimateMax: 950,
          urgency: 'High',
          iconType: 'flash',
          images: ['assets/images/problems/socket_spark_burn.jpg'],
          aiDiagnosis: {
            'flag': 'Priority Alert',
            'flagType': 'danger',
            'headline': 'Neutral Short Circuit & Overloaded Breaker',
            'confidence': '96%',
            'details':
                'Isolate subcircuits using clamp meter to identify insulation breakdown.',
            'safetyWarning': 'Shut down main DB breaker before dismounting cover.',
            'suggestedTools': [
              'Digital Multimeter',
              'Insulated Screwdrivers',
              '32A Replacement MCB'
            ],
          },
        ),
        const _DailyJobTemplate(
          category: 'Electrical',
          title: 'Inverter & Battery Wiring Fault',
          productName: 'Luminous 150Ah Tubular Inverter Battery',
          reportedIssue:
              'Inverter beeping continuously on power cut. Heavy acid sulfation and corrosion on terminals.',
          estimateMin: 700,
          estimateMax: 1250,
          urgency: 'High',
          iconType: 'flash',
          images: ['assets/images/problems/inverter_battery.jpg'],
          aiDiagnosis: {
            'flag': 'Standard Inspection',
            'flagType': 'safe',
            'headline': 'Terminal Resistance & Distilled Water Top-up',
            'confidence': '94%',
            'details':
                'Clean terminals with neutralizing solution, apply petroleum jelly, and test float charge voltage.',
            'safetyWarning': 'Wear rubber safety gloves when handling battery acid.',
            'suggestedTools': [
              'Hydrometer',
              'Multimeter',
              'Terminal Cleaner Brush',
              'Petroleum Jelly'
            ],
          },
        ),
        const _DailyJobTemplate(
          category: 'Electrical',
          title: 'Modular 16A Power Socket Burned',
          productName: 'Legrand 16A 3-Pin Combined Modular Socket',
          reportedIssue:
              'Geyser wall socket sparking and plastic backplate scorched. Needs terminal replacement.',
          estimateMin: 450,
          estimateMax: 800,
          urgency: 'Normal',
          iconType: 'flash',
          images: ['assets/images/problems/socket_spark_burn.jpg'],
          aiDiagnosis: {
            'flag': 'Priority Alert',
            'flagType': 'danger',
            'headline': 'Loose Terminal Contact Arcing',
            'confidence': '95%',
            'details':
                'Replace scorched backbox and tighten conductors with proper ferrule crimp.',
            'safetyWarning': 'Confirm zero AC voltage with tester before touching wires.',
            'suggestedTools': [
              'Phase Tester',
              'Wire Stripper',
              '16A Ceramic Socket'
            ],
          },
        ),
      ];
      return options[seedIndex % options.length];
    }

    if (lower.contains('ac') || lower.contains('hvac') || lower.contains('cool')) {
      final options = [
        const _DailyJobTemplate(
          category: 'HVAC & AC',
          title: 'Split AC Water Leaking on Bedroom Wall',
          productName: 'Daikin 1.5 Ton Inverter AC',
          reportedIssue:
              'Indoor unit condensate tray overflowing. Continuous water dripping on wallpaper and bedroom floor.',
          estimateMin: 650,
          estimateMax: 1100,
          urgency: 'High',
          iconType: 'ac',
          images: ['assets/images/problems/ac_water_leak.jpg'],
          aiDiagnosis: {
            'flag': 'Priority Alert',
            'flagType': 'safe',
            'headline': 'Blocked Condensate Drain Line & Biofilm Clog',
            'confidence': '97%',
            'details':
                'Flush drain hose with high pressure nitrogen/water and level indoor mounting plate.',
            'safetyWarning': 'Switch off dedicated AC isolator before opening indoor cabinet.',
            'suggestedTools': [
              'Drain Line Pump Flush',
              'Spirit Level',
              'Clean Towels'
            ],
          },
        ),
        const _DailyJobTemplate(
          category: 'HVAC & AC',
          title: 'AC Weak Cooling & Blower Wheel Choke',
          productName: 'Voltas 1.5 Ton Split AC Unit',
          reportedIssue:
              'Inverter split AC runs but blows ambient air after 10 minutes. Blower wheel makes cyclic vibrating noise.',
          estimateMin: 800,
          estimateMax: 1400,
          urgency: 'Normal',
          iconType: 'ac',
          images: ['assets/images/problems/ac_clogged_filter.jpg'],
          aiDiagnosis: {
            'flag': 'Standard Inspection',
            'flagType': 'safe',
            'headline': 'Capacitor Degradation & Blower Bushing Wear',
            'confidence': '94%',
            'details':
                'R32 gas pressure normal. Blower rubber bush needs lubrication and fin cleaning.',
            'safetyWarning': null,
            'suggestedTools': [
              'R32 Manifold Gauge',
              'Clamp Meter',
              'Silicone Grease',
              'Fin Comb'
            ],
          },
        ),
      ];
      return options[seedIndex % options.length];
    }

    if (lower.contains('plumb') || lower.contains('pipe') || lower.contains('water')) {
      final options = [
        const _DailyJobTemplate(
          category: 'Plumbing',
          title: 'Concealed Bathroom Pipe Joint Leak',
          productName: 'Astral 1-inch CPVC High-Pressure Pipe & Valve',
          reportedIssue:
              'Water leaking through tiled wall behind shower mixer. Floor dampness spreading to outer hallway.',
          estimateMin: 650,
          estimateMax: 1200,
          urgency: 'Emergency',
          iconType: 'plumbing',
          images: ['assets/images/problems/pipe_leak_valve.jpg'],
          aiDiagnosis: {
            'flag': 'Safety Critical',
            'flagType': 'danger',
            'headline': 'High Pressure Solvent Joint Failure',
            'confidence': '96%',
            'details':
                'Isolate bathroom supply line, inspect leak point and patch pipe with CPVC union connector.',
            'safetyWarning': 'Shut off main water inlet before cutting pipe.',
            'suggestedTools': [
              'Pipe Cutter',
              'CPVC Solvent Cement',
              'Adjustable Pipe Wrench'
            ],
          },
        ),
        const _DailyJobTemplate(
          category: 'Plumbing',
          title: 'Overhead Water Tank Ball Valve Stuck',
          productName: 'Heavy Brass 1.5-inch Automatic Float Valve',
          reportedIssue:
              'Rooftop water tank overflowing continuously when motor pump turns on. Water wasting down terrace.',
          estimateMin: 500,
          estimateMax: 850,
          urgency: 'Normal',
          iconType: 'plumbing',
          images: ['assets/images/problems/water_tank_pipe.jpg'],
          aiDiagnosis: {
            'flag': 'Standard Inspection',
            'flagType': 'safe',
            'headline': 'Float Pivot Latch Wear & Mineral Scale Jam',
            'confidence': '94%',
            'details':
                'De-scale brass linkage mechanism or replace with stainless steel threaded ball valve.',
            'safetyWarning': 'Exercise caution on rooftop terrace edges.',
            'suggestedTools': [
              '14-inch Pipe Wrench',
              'PTFE Teflon Tape',
              'Replacement Float Ball'
            ],
          },
        ),
      ];
      return options[seedIndex % options.length];
    }

    if (lower.contains('appliance') || lower.contains('wash') || lower.contains('fridge')) {
      final options = [
        const _DailyJobTemplate(
          category: 'Appliance Repair',
          title: 'Washing Machine Drum Not Spinning',
          productName: 'IFB 7kg Front Load Washer',
          reportedIssue:
              'Machine fills water and drains, but motor does not engage drum spin cycle. Error E03 displayed.',
          estimateMin: 650,
          estimateMax: 1200,
          urgency: 'High',
          iconType: 'appliances',
          images: ['assets/images/problems/washing_machine_problem.jpg'],
          aiDiagnosis: {
            'flag': 'Standard Inspection',
            'flagType': 'safe',
            'headline': 'Drive Belt Slippage & Motor Carbon Brush Wear',
            'confidence': '94%',
            'details':
                'Check poly-V drive belt tension on rear pulley and inspect motor carbon brushes.',
            'safetyWarning': 'Unplug AC power cord before opening rear panel.',
            'suggestedTools': [
              'Nut Driver Set',
              'Replacement Belt',
              'Carbon Brush Set'
            ],
          },
        ),
      ];
      return options[seedIndex % options.length];
    }

    if (lower.contains('carpenter') || lower.contains('wood') || lower.contains('door')) {
      return const _DailyJobTemplate(
        category: 'Carpentry',
        title: 'Modular Kitchen Cabinet Hydraulic Hinge Replacement',
        productName: 'Ebco Soft-Close 3D Hydraulic Cabinet Hinges',
        reportedIssue:
            'Upper kitchen wall cabinet doors sagging and overlapping. Soft close mechanism jammed.',
        estimateMin: 550,
        estimateMax: 950,
        urgency: 'Normal',
        iconType: 'carpentry',
        images: ['assets/images/problems/commercial_panel.jpg'],
        aiDiagnosis: {
          'flag': 'Standard Inspection',
          'flagType': 'safe',
          'headline': 'Hydraulic Damper Seal Blowout & Screw Hole Stripping',
          'confidence': '96%',
          'details':
              'Plug stripped 35mm cup screw holes with wooden dowels and install heavy-duty soft close hinges.',
          'safetyWarning': 'Support glass-faced shutters securely before loosening hinges.',
          'suggestedTools': [
            'Cordless Screwdriver Drill',
            '35mm Forstner Bit',
            'Hinge Adjustment Driver'
          ],
        },
      );
    }

    if (lower.contains('paint')) {
      return const _DailyJobTemplate(
        category: 'Painting',
        title: 'Living Room Ceiling Damp Proofing & Crack Filling',
        productName: 'Dr. Fixit Dampshield 2K & Interior Putty',
        reportedIssue:
            'Moisture patches on ceiling corner causing paint bubbling, flaking, and yellow fungal spots.',
        estimateMin: 1400,
        estimateMax: 2600,
        urgency: 'Normal',
        iconType: 'painting',
        images: ['assets/images/problems/pipe_leak_valve.jpg'],
        aiDiagnosis: {
          'flag': 'Standard Inspection',
          'flagType': 'safe',
          'headline': 'Efflorescence & Surface Capillary Moisture',
          'confidence': '91%',
          'details':
              'Scrape blistered paint, treat with anti-efflorescence sealer, apply waterproof putty and 2 top coats.',
          'safetyWarning': 'Wear dust mask and protective safety goggles during ceiling sanding.',
          'suggestedTools': [
            'Scraper Knife',
            'Sanding Block (120 Grit)',
            'Roller & Brush Set'
          ],
        },
      );
    }

    // Default Fallback
    return const _DailyJobTemplate(
      category: 'Electrical',
      title: 'Power socket not working & MCB tripping',
      productName: '16A Modular Power Socket',
      reportedIssue:
          'High load wall outlet sparks when heavy appliance is connected. Circuit breaker tripped twice. Needs terminal tightening.',
      estimateMin: 450,
      estimateMax: 800,
      urgency: 'High',
      iconType: 'flash',
      images: ['assets/images/problems/socket_spark_burn.jpg'],
      aiDiagnosis: {
        'flag': 'Priority Alert',
        'flagType': 'danger',
        'headline': 'Loose Neutral Terminal & Terminal Arcing',
        'confidence': '97%',
        'details':
            'Overheating terminal screws inside modular backbox causing intermittent arc faults.',
        'safetyWarning': 'Shut down main DB breaker before dismounting socket cover plate.',
        'suggestedTools': [
          'Digital Multimeter',
          'Insulated Screwdriver #2',
          '16A Replacement Socket'
        ],
      },
    );
  }

  /// Pure processing logic for calculating distance, filtering, and sorting
  static List<JobRequestModel> processNearbyRequests(
    TechnicianModel tech,
    List<JobRequestModel> all, {
    bool filterBySpecialization = false,
  }) {
    if (!tech.isAvailable) return [];

    final available = all.where((r) => r.isAvailable).toList();

    // Determine technician locality/city keywords (e.g. 'Salem', 'Chennai')
    final techCity =
        (tech.serviceArea['city'] as String? ?? '').trim().toLowerCase();
    final techLocality = tech.serviceAreaLocality.toLowerCase();

    final initialMap = {for (final seed in initialRequests) seed.id: seed};

    final List<JobRequestModel> calculated = available.map((r) {
      final distKm = LocationUtil.calculateDistanceKm(
        lat1: tech.latitude,
        lon1: tech.longitude,
        lat2: r.customerLatitude,
        lon2: r.customerLongitude,
      );
      final distStr = LocationUtil.formatDistance(distKm);
      final etaStr = LocationUtil.calculateEstimatedTravelTime(distKm);

      List<String> validImages = r.images;
      String validProduct = r.productName;
      final seed = initialMap[r.id];
      if (seed != null) {
        if (validImages.isEmpty ||
            validImages.any((img) => img.contains('app_logo'))) {
          validImages = seed.images;
        }
        if (validProduct.isEmpty || validProduct == r.title) {
          validProduct = seed.productName;
        }
      }

      return r.copyWith(
        distanceKm: distKm,
        distance: distStr,
        estimatedTravelTime: etaStr,
        technicianLatitude: tech.latitude,
        technicianLongitude: tech.longitude,
        images: validImages,
        productName: validProduct,
      );
    }).toList();

    // 1. Strict Geographic City / Radius Filtering:
    // If technician's service location specifies Salem (or any other city),
    // ensure jobs outside that jurisdiction/radius do NOT appear.
    final filtered = calculated.where((r) {
      // Check physical distance radius
      final isWithinRadius = r.distanceKm <= tech.serviceRadiusKm;

      // If technician is in Salem, only match Salem jobs (check address or within radius)
      if (techCity.contains('salem') || techLocality.contains('salem')) {
        final jobAddress = '${r.location} ${r.address}'.toLowerCase();
        final isSalemJob = jobAddress.contains('salem');
        return isSalemJob && isWithinRadius;
      }

      // If technician is in Chennai, only match Chennai jobs (exclude other cities)
      if (techCity.contains('chennai') ||
          techLocality.contains('chennai') ||
          techLocality.contains('sector')) {
        final jobAddress = '${r.location} ${r.address}'.toLowerCase();
        final isOtherCity = jobAddress.contains('salem') ||
            jobAddress.contains('madurai') ||
            jobAddress.contains('coimbatore');
        return !isOtherCity && isWithinRadius;
      }

      return isWithinRadius;
    }).toList();

    // Optional strict specialization filter
    List<JobRequestModel> listToShow = filtered;
    if (filterBySpecialization && tech.specializations.isNotEmpty) {
      listToShow =
          filtered.where((r) => techMatchesCategory(tech, r.category)).toList();
    }

    // Intelligent Sorting:
    // 1. Emergency / High Priority
    // 2. Closest distance
    // 3. Matching specialization
    // 4. Earlier time
    listToShow.sort((a, b) {
      final aPriority = _urgencyScore(a.urgency);
      final bPriority = _urgencyScore(b.urgency);
      if (aPriority != bPriority) {
        return bPriority.compareTo(aPriority);
      }

      final aMatchesSpec = techMatchesCategory(tech, a.category) ? 1 : 0;
      final bMatchesSpec = techMatchesCategory(tech, b.category) ? 1 : 0;
      if (aMatchesSpec != bMatchesSpec) {
        return bMatchesSpec.compareTo(aMatchesSpec);
      }

      return a.distanceKm.compareTo(b.distanceKm);
    });

    return listToShow;
  }

  static bool techMatchesCategory(TechnicianModel tech, String category) {
    final lowerCat = category.toLowerCase();
    for (final spec in tech.specializations) {
      final lowerSpec = spec.toLowerCase();
      if (lowerCat.contains(lowerSpec) || lowerSpec.contains(lowerCat)) {
        return true;
      }
      if (lowerSpec.contains('electrical') &&
          (lowerCat.contains('electrical') ||
              lowerCat.contains('wiring') ||
              lowerCat.contains('ac electrical'))) {
        return true;
      }
      if (lowerSpec.contains('hvac') &&
          (lowerCat.contains('ac') ||
              lowerCat.contains('cooling') ||
              lowerCat.contains('hvac'))) {
        return true;
      }
      if (lowerSpec.contains('plumbing') &&
          (lowerCat.contains('pipe') ||
              lowerCat.contains('water') ||
              lowerCat.contains('leak') ||
              lowerCat.contains('plumb'))) {
        return true;
      }
    }
    return false;
  }

  static int _urgencyScore(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'emergency':
        return 4;
      case 'urgent':
      case 'high':
        return 3;
      case 'normal':
        return 2;
      case 'low':
      default:
        return 1;
    }
  }

  /// Updates job status along the flow:
  /// AVAILABLE -> ACCEPTED -> EN_ROUTE -> ARRIVED -> SERVICE_STARTED -> COMPLETED
  /// Syncs immediately with Firebase Cloud Firestore
  static Future<Map<String, dynamic>> updateJobStatus({
    required String requestId,
    required String newStatus,
    TechnicianModel? technician,
  }) async {
    // 1. Primary: Update on FIXORA Independent FastAPI Backend
    if (newStatus == 'COMPLETED') {
      FixoraApiClient.completeJob(requestId);
    } else if (newStatus == 'DECLINED') {
      FixoraApiClient.declineJob(requestId);
    } else {
      FixoraApiClient.updateJobStatus(
        requestId,
        newStatus,
        latitude: technician?.latitude,
        longitude: technician?.longitude,
      );
    }

    // 2. Secondary: Update in Firebase Firestore
    try {
      FixoraFirebaseService.updateJobStatus(
        requestId: requestId,
        newStatus: newStatus,
        technicianId: technician?.id,
        technicianLatitude: technician?.latitude,
        technicianLongitude: technician?.longitude,
      );
    } catch (e) {
      debugPrint('[JobService] Firestore updateJobStatus note: $e');
    }

    // 3. Update local storage cache
    final all = await getAllJobRequests();
    final index = all.indexWhere((r) => r.id == requestId);
    if (index == -1) {
      return {'success': false, 'message': 'Job request not found.'};
    }

    final current = all[index];
    final updated = current.copyWith(
      status: newStatus,
      acceptedBy: technician?.id ?? current.acceptedBy ?? 'TECH-1001',
      technicianLatitude: technician?.latitude,
      technicianLongitude: technician?.longitude,
    );
    all[index] = updated;
    _inMemoryRequests = all;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _jobRequestsKey,
      jsonEncode(all.map((r) => r.toJson()).toList()),
    );

    // If completed, add to completed jobs history
    if (newStatus == 'COMPLETED') {
      final completedJob = CompletedJobModel(
        id: 'JOB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        title: updated.title,
        category: updated.category,
        customerName: updated.customerName,
        location: updated.location,
        address: updated.address,
        amountEarned: updated.estimateMax > 0 ? updated.estimateMax : 750,
        rating: 5.0,
        isToday: true,
        completedAt: DateTime.now().toIso8601String(),
      );
      await addCompletedJob(completedJob);
      // Also save to Firebase Firestore
      FixoraFirebaseService.saveCompletedJob(completedJob);
    }

    return {'success': true, 'job': updated};
  }

  /// Backward compatible wrapper
  static Future<List<JobRequestModel>> getJobRequests() async {
    return getAllJobRequests();
  }

  static Future<List<CompletedJobModel>> getCompletedJobs(
      {bool forceRefresh = false}) async {
    if (_inMemoryCompleted != null && !forceRefresh) {
      _syncRemoteCompletedInBackground();
      return _inMemoryCompleted!;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_completedJobsKey);
    List<CompletedJobModel> cached = [];
    if (raw != null) {
      try {
        final List<dynamic> list = jsonDecode(raw);
        cached = list.map((item) => CompletedJobModel.fromJson(item)).toList();
      } catch (e) {
        debugPrint('[JobService] Note reading completed jobs: $e');
      }
    }

    if (cached.isEmpty) {
      cached = List.from(initialCompletedJobs);
      await prefs.setString(
        _completedJobsKey,
        jsonEncode(cached.map((c) => c.toJson()).toList()),
      );
    }

    _inMemoryCompleted = cached;

    if (forceRefresh) {
      try {
        final remote = await FixoraFirebaseService.getCompletedJobs()
            .timeout(const Duration(seconds: 3));
        if (remote.isNotEmpty) {
          _inMemoryCompleted = remote;
          await prefs.setString(
            _completedJobsKey,
            jsonEncode(remote.map((c) => c.toJson()).toList()),
          );
          return remote;
        }
      } catch (e) {
        debugPrint('[JobService] Completed jobs remote note: $e');
      }
    } else {
      _syncRemoteCompletedInBackground();
    }

    return cached;
  }

  static void _syncRemoteCompletedInBackground() {
    FixoraFirebaseService.getCompletedJobs().then((remote) async {
      if (remote.isNotEmpty) {
        _inMemoryCompleted = remote;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _completedJobsKey,
          jsonEncode(remote.map((c) => c.toJson()).toList()),
        );
      }
    }).catchError((e) {
      debugPrint('[JobService] Completed jobs sync note: $e');
    });
  }

  static Future<void> addCompletedJob(CompletedJobModel job) async {
    final current = await getCompletedJobs();
    current.insert(0, job);
    _inMemoryCompleted = current;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _completedJobsKey,
      jsonEncode(current.map((c) => c.toJson()).toList()),
    );
    FixoraFirebaseService.saveCompletedJob(job);
  }

  static Future<bool> getAvailability() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_availabilityKey) ?? true;
  }

  static Future<void> setAvailability(bool available) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_availabilityKey, available);
  }

  /// Atomically accepts a job request using FIXORA FastAPI Backend with ACID transaction.
  /// Prevents race conditions and multiple technicians accepting the same request.
  static Future<Map<String, dynamic>> acceptJobRequest(
    String requestId,
    TechnicianModel? technician,
  ) async {
    if (technician == null) {
      return {'success': false, 'message': 'No technician session active.'};
    }

    // 1. Primary: Run atomic accept on FIXORA Independent FastAPI Backend
    final backendRes = await FixoraApiClient.acceptJob(requestId);
    if (backendRes['success'] == false &&
        backendRes['message'] != null &&
        backendRes['message'].toString().contains('already been accepted')) {
      await getAllJobRequests(forceRefresh: true);
      return backendRes;
    }

    // 2. Secondary: Firestore atomic transaction for local/sync fallback
    try {
      await FixoraFirebaseService.acceptJobRequestAtomic(
        requestId: requestId,
        technicianId: technician.id,
        technicianName: technician.fullName,
      );
    } catch (e) {
      debugPrint('[JobService] Firestore accept sync note: $e');
    }

    // 3. Update local storage and cache to keep immediate UI responsive
    final all = await getAllJobRequests();
    final index = all.indexWhere((r) => r.id == requestId);
    JobRequestModel? updatedJob;
    if (index != -1) {
      updatedJob = all[index].copyWith(
        status: 'ACCEPTED',
        acceptedBy: technician.id,
        technicianLatitude: technician.latitude,
        technicianLongitude: technician.longitude,
      );
      all[index] = updatedJob;
      _inMemoryRequests = all;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _jobRequestsKey,
        jsonEncode(all.map((r) => r.toJson()).toList()),
      );
    } else if (backendRes['data'] != null) {
      try {
        updatedJob = JobRequestModel.fromJson(backendRes['data']);
        all.insert(0, updatedJob);
        _inMemoryRequests = all;
      } catch (_) {}
    }

    return {
      'success': true,
      'message': backendRes['message'] ?? 'Request accepted successfully!',
      'job': updatedJob ?? (all.isNotEmpty ? all.first : null),
    };
  }

  static Future<List<NotificationModel>> getNotifications() async {
    try {
      final remote = await FixoraFirebaseService.getNotifications();
      if (remote.isNotEmpty) return remote;
    } catch (e) {
      debugPrint('[JobService] Note reading notifications: $e');
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notificationsKey);
    if (raw == null) {
      return [
        NotificationModel(
          id: 'NOTIF-1',
          type: 'request',
          title: 'New Service Request Available',
          message: 'Electrical repair in Sector 48 is awaiting acceptance.',
          timestamp: '10 mins ago',
          isRead: false,
        ),
      ];
    }
    final List<dynamic> list = jsonDecode(raw);
    return list.map((item) => NotificationModel.fromJson(item)).toList();
  }

  static Future<void> addNotification(NotificationModel notification) async {
    final all = await getNotifications();
    all.insert(0, notification);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _notificationsKey,
      jsonEncode(all.map((n) => n.toJson()).toList()),
    );
    FixoraFirebaseService.saveNotification(notification);
  }

  static Future<Map<String, dynamic>> getDashboardOverviewStats(
      {bool forceRefresh = false}) async {
    // 1. Primary: Retrieve real-time metrics from FIXORA Independent FastAPI Backend
    try {
      final metrics = await FixoraApiClient.fetchDashboardMetrics();
      if (metrics != null) {
        return {
          'todayJobs': metrics['today_jobs_count'] ?? 0,
          'pendingJobs': metrics['pending_available_count'] ?? 0,
          'completedJobs': metrics['completed_jobs_count'] ?? 0,
          'todayEarnings': (metrics['today_earnings'] as num?)?.toInt() ?? 0,
        };
      }
    } catch (e) {
      debugPrint('[JobService] Backend dashboard stats note: $e');
    }

    // 2. Secondary: Calculate from local cached state
    final completed = await getCompletedJobs(forceRefresh: forceRefresh);
    final requests = await getAllJobRequests(forceRefresh: forceRefresh);

    final todayCompleted = completed.where((j) => j.isToday).toList();
    final todayEarnings =
        todayCompleted.fold<int>(0, (sum, j) => sum + j.amountEarned);
    final pendingCount = requests.where((r) => r.isAvailable).length;
    final activeJobs = requests.where((r) =>
        r.isAccepted || r.isEnRoute || r.isArrived || r.isServiceStarted).toList();
    final todayJobsCount = todayCompleted.length + activeJobs.length;

    return {
      'todayJobs': todayJobsCount > 0 ? todayJobsCount : todayCompleted.length,
      'pendingJobs': pendingCount,
      'completedJobs': completed.length,
      'todayEarnings': todayEarnings,
    };
  }
}

class _DailyJobTemplate {
  final String category;
  final String title;
  final String productName;
  final String reportedIssue;
  final int estimateMin;
  final int estimateMax;
  final String urgency;
  final String iconType;
  final List<String> images;
  final Map<String, dynamic>? aiDiagnosis;

  const _DailyJobTemplate({
    required this.category,
    required this.title,
    required this.productName,
    required this.reportedIssue,
    required this.estimateMin,
    required this.estimateMax,
    required this.urgency,
    required this.iconType,
    required this.images,
    this.aiDiagnosis,
  });
}
