import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/technician_model.dart';
import '../core/utils/crypto_util.dart';
import 'auth_service.dart';
import 'fixora_api_client.dart';

class TechnicianService {
  static const String _techniciansKey = '@fixora_expert_technicians_v2';
  static const String _sessionKey = '@fixora_expert_current_session_v2';

  static final List<TechnicianModel> initialTechnicians = [
    TechnicianModel(
      id: 'TECH-1001',
      displayId: 'FXR-0234',
      fullName: 'Arun Varma',
      mobileNumber: '9876543210',
      email: 'arun.varma@fixora.com',
      passwordHash: CryptoUtil.hashPassword('expert123'),
      specializations: ['Electrical', 'HVAC & AC'],
      experience: 'Master / 8+ Years',
      serviceArea: {
        'state': 'Tamil Nadu',
        'city': 'Chennai',
        'locality': 'Sector 48, Metro Industrial Area',
        'radiusKm': 10,
        'latitude': 13.0827,
        'longitude': 80.2107,
      },
      documents: {
        'govId': {
          'name': 'aadhaar_card_arun.pdf',
          'size': 1420500,
          'type': 'application/pdf',
          'status': 'approved',
          'uploadedAt': DateTime.now()
              .subtract(const Duration(days: 30))
              .toIso8601String(),
        },
        'tradeLicence': {
          'name': 'electrical_licence_a_grade.pdf',
          'size': 980200,
          'type': 'application/pdf',
          'status': 'approved',
          'uploadedAt': DateTime.now()
              .subtract(const Duration(days: 30))
              .toIso8601String(),
        },
        'profilePhoto': {
          'name': 'arun_uniform_photo.jpg',
          'size': 750300,
          'type': 'image/jpeg',
          'status': 'approved',
          'uploadedAt': DateTime.now()
              .subtract(const Duration(days: 30))
              .toIso8601String(),
        },
      },
      mobileOtpVerified: true,
      verificationStatus: 'approved',
      availabilityStatus: 'AVAILABLE',
      latitude: 13.0827,
      longitude: 80.2107,
      serviceRadiusKm: 10,
      createdAt:
          DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    ),
  ];

  static Future<List<TechnicianModel>> getAllTechnicians() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_techniciansKey);
    if (raw == null) {
      await prefs.setString(
        _techniciansKey,
        jsonEncode(initialTechnicians.map((t) => t.toJson()).toList()),
      );
      return initialTechnicians;
    }
    final List<dynamic> list = jsonDecode(raw);
    return list.map((item) => TechnicianModel.fromJson(item)).toList();
  }

  static TechnicianModel? _inMemorySession;
  static TechnicianModel? get currentSessionSync => _inMemorySession;

  static List<String> mapSpecializationsToSlugs(List<String> specs) {
    final slugs = <String>{};
    for (final s in specs) {
      final lower = s.toLowerCase();
      if (lower.contains('electric')) {
        slugs.addAll(['electrical-repair', 'short-circuit-triage', 'ceiling-fan-repair']);
      } else if (lower.contains('hvac') || lower.contains('ac')) {
        slugs.add('ac-water-leakage');
      } else if (lower.contains('plumb')) {
        slugs.addAll(['pipe-leakage-fix', 'tap-valve-replacement']);
      } else if (lower.contains('appliance')) {
        slugs.addAll(['washing-machine-repair', 'refrigerator-cooling-check', 'ceiling-fan-repair']);
      } else if (lower.contains('vehicle') || lower.contains('auto') || lower.contains('mechanic')) {
        slugs.addAll([
          'car-puncture-repair',
          'car-breakdown-assistance',
          'two-wheeler-repair',
          'battery-jumpstart',
          'brake-clutch-triage',
        ]);
      }
    }
    return slugs.toList();
  }

  static TechnicianModel _hydrateFromBackendUser(
    Map<String, dynamic> userData,
    List<Map<String, dynamic>> caps, {
    TechnicianModel? existing,
  }) {
    final prof = userData['provider_profile'] as Map<String, dynamic>? ?? {};
    final userId = userData['id'];
    final profId = prof['id'];
    final bool isOnline = prof['is_online'] == true;
    final rawVer = (prof['verification_status'] ?? 'pending').toString().toLowerCase();
    final mappedVer = (rawVer == 'verified' || rawVer == 'approved') ? 'approved' : rawVer;

    final city = (prof['operating_city'] as String?) ?? 'Chennai';
    final double lat = (prof['current_latitude'] as num?)?.toDouble() ??
        existing?.latitude ??
        13.0827;
    final double lon = (prof['current_longitude'] as num?)?.toDouble() ??
        existing?.longitude ??
        80.2107;
    final int radiusKm =
        ((prof['service_radius_km'] as num?)?.round() ?? existing?.serviceRadiusKm ?? 15)
            .clamp(1, 200);
    final double expYears = (prof['experience_years'] as num?)?.toDouble() ?? 3.0;

    final capSpecs = <String>{};
    for (final c in caps) {
      final catName = (c['category_name'] ?? c['service_name'] ?? '').toString();
      if (catName.isNotEmpty) capSpecs.add(catName);
    }

    final existingAvail = existing?.availabilityStatus;
    final resolvedAvail = isOnline
        ? (existingAvail == 'BUSY' ? 'BUSY' : 'AVAILABLE')
        : 'OFFLINE';

    return TechnicianModel(
      id: 'TECH-$userId',
      displayId: existing?.displayId.isNotEmpty == true ? existing!.displayId : 'FXR-${profId ?? userId}',
      fullName: (userData['full_name'] as String?) ?? existing?.fullName ?? 'Fixora Expert',
      mobileNumber: (userData['phone_number'] as String?) ?? existing?.mobileNumber ?? '',
      email: (userData['email'] as String?) ?? existing?.email ?? '',
      passwordHash: existing?.passwordHash ?? '',
      specializations: capSpecs.isNotEmpty
          ? capSpecs.toList()
          : (existing?.specializations ?? ['General Maintenance']),
      experience: existing?.experience ?? '${expYears.toStringAsFixed(0)}+ Years',
      serviceArea: {
        'state': 'Tamil Nadu',
        'city': city,
        'locality': city,
        'radiusKm': radiusKm,
        'latitude': lat,
        'longitude': lon,
        if (profId != null) 'providerProfileId': profId,
      },
      documents: existing?.documents ?? const {},
      mobileOtpVerified: true,
      verificationStatus: mappedVer,
      availabilityStatus: resolvedAvail,
      latitude: lat,
      longitude: lon,
      serviceRadiusKm: radiusKm,
      profileImageUrl: existing?.profileImageUrl,
      createdAt: existing?.createdAt ?? DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  static Future<TechnicianModel?> getCurrentSession(
      {bool forceRemote = false}) async {
    if (_inMemorySession != null && !forceRemote) {
      return _inMemorySession;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    TechnicianModel? localModel;

    if (raw != null) {
      try {
        localModel = TechnicianModel.fromJson(jsonDecode(raw));
        _inMemorySession = localModel;
      } catch (e) {
        debugPrint('[TechnicianService] Cache parse note: $e');
      }
    } else {
      // Check if active persistent auth session has technician data
      final authSession = AuthService.currentSession;
      if (authSession != null &&
          authSession.role == 'technician' &&
          authSession.userData != null) {
        localModel = TechnicianModel.fromJson(authSession.userData!);
        await setCurrentSession(localModel);
      }
    }

    if (forceRemote) {
      final token = await FixoraApiClient.getToken();
      if (token != null && token.isNotEmpty) {
        final remoteUser = await FixoraApiClient.fetchCurrentUserProfile();
        if (remoteUser != null && remoteUser['role'] == 'service_provider') {
          final caps = await FixoraApiClient.fetchCapabilities();
          localModel = _hydrateFromBackendUser(remoteUser, caps, existing: localModel);
          await setCurrentSession(localModel);
        }
      }
    }

    return localModel;
  }

  static Future<void> setCurrentSession(TechnicianModel technician) async {
    _inMemorySession = technician;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(technician.toJson()));
  }

  static Future<void> clearCurrentSession({bool notifyAuth = true}) async {
    _inMemorySession = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    if (notifyAuth) {
      await AuthService.logout(clearTechnician: false);
    }
  }

  static Future<Map<String, dynamic>> setAvailabilityStatus(
      String status) async {
    final current = await getCurrentSession();
    if (current == null) return {'success': false, 'message': 'No session'};

    // Sync explicit ONLINE/OFFLINE transitions to FIXORA Backend (keep BUSY local without going offline)
    final token = await FixoraApiClient.getToken();
    if (token != null && token.isNotEmpty && status != 'BUSY') {
      final res = await FixoraApiClient.setAvailabilityDetailed(status == 'AVAILABLE');
      if (res['success'] != true) {
        return {
          'success': false,
          'message': res['message'] ?? 'Failed to update availability.',
        };
      }
    }

    final updated = current.copyWith(
      availabilityStatus: status,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await setCurrentSession(updated);

    // Sync to all technicians cache
    final all = await getAllTechnicians();
    final index = all.indexWhere((t) => t.id == current.id);
    if (index != -1) {
      all[index] = updated;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _techniciansKey,
        jsonEncode(all.map((t) => t.toJson()).toList()),
      );
    }

    return {'success': true, 'technician': updated};
  }

  static Future<Map<String, dynamic>> updateServiceArea({
    required String locality,
    required int radiusKm,
    double? latitude,
    double? longitude,
  }) async {
    final current = await getCurrentSession();
    if (current == null) return {'success': false, 'message': 'No session'};

    // Sync to FIXORA Backend first when authenticated
    final token = await FixoraApiClient.getToken();
    if (token != null && token.isNotEmpty) {
      final res = await FixoraApiClient.updateServiceAreaDetailed(
        locality: locality,
        radiusKm: radiusKm,
        latitude: latitude,
        longitude: longitude,
      );
      if (res['success'] != true) {
        return {
          'success': false,
          'message': res['message'] ?? 'Failed to update service area.',
        };
      }
    }

    final newArea = Map<String, dynamic>.from(current.serviceArea);
    newArea['locality'] = locality;
    newArea['radiusKm'] = radiusKm;
    if (latitude != null) newArea['latitude'] = latitude;
    if (longitude != null) newArea['longitude'] = longitude;

    final updated = current.copyWith(
      serviceArea: newArea,
      serviceRadiusKm: radiusKm,
      latitude: latitude ?? current.latitude,
      longitude: longitude ?? current.longitude,
      updatedAt: DateTime.now().toIso8601String(),
    );

    await setCurrentSession(updated);

    // Also update in all technicians cache
    final all = await getAllTechnicians();
    final index = all.indexWhere((t) => t.id == current.id);
    if (index != -1) {
      all[index] = updated;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _techniciansKey,
        jsonEncode(all.map((t) => t.toJson()).toList()),
      );
    }

    return {'success': true, 'technician': updated};
  }

  static Future<Map<String, dynamic>> loginTechnician({
    required String identifier,
    required String password,
  }) async {
    final cleanId = identifier.trim().toLowerCase();
    final hash = CryptoUtil.hashPassword(password);

    // 1. Primary: Authenticate through FIXORA Independent FastAPI Backend
    final backendRes = await FixoraApiClient.loginProvider(
      identifier: identifier,
      password: password,
    );

    if (backendRes['success'] == true) {
      final remoteUser = await FixoraApiClient.fetchCurrentUserProfile();
      final caps = await FixoraApiClient.fetchCapabilities();

      final all = await getAllTechnicians();
      final cachedExisting = all.cast<TechnicianModel?>().firstWhere(
            (t) =>
                t!.mobileNumber == cleanId ||
                t.email.toLowerCase() == cleanId ||
                t.displayId.toLowerCase() == cleanId,
            orElse: () => null,
          );

      TechnicianModel tech;
      if (remoteUser != null) {
        tech = _hydrateFromBackendUser(remoteUser, caps, existing: cachedExisting);
      } else {
        tech = cachedExisting ??
            TechnicianModel(
              id: 'TECH-${backendRes['userId']}',
              displayId: 'FXR-0${backendRes['userId']}',
              fullName: backendRes['fullName'] ?? identifier.split('@')[0],
              mobileNumber: identifier.contains('@') ? '' : identifier,
              email: backendRes['email'] ?? identifier,
              passwordHash: hash,
              specializations: ['General Maintenance'],
              experience: '5+ Years',
              serviceArea: {
                'state': 'Tamil Nadu',
                'city': 'Chennai',
                'locality': 'Chennai',
                'radiusKm': 15,
                'latitude': 13.0827,
                'longitude': 80.2107,
              },
              verificationStatus: 'approved',
              availabilityStatus: 'AVAILABLE',
              latitude: 13.0827,
              longitude: 80.2107,
              serviceRadiusKm: 15,
              documents: const {},
              mobileOtpVerified: true,
              createdAt: DateTime.now().toIso8601String(),
              updatedAt: DateTime.now().toIso8601String(),
            );
      }

      all.removeWhere((t) => t.id == tech.id || t.email.toLowerCase() == tech.email.toLowerCase());
      all.add(tech);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_techniciansKey, jsonEncode(all.map((t) => t.toJson()).toList()));

      await setCurrentSession(tech);
      return {'success': true, 'technician': tech};
    } else if (backendRes['networkError'] != true) {
      // Backend returned explicit 401 or 403 error
      return {
        'success': false,
        'message': backendRes['message'] ?? 'Authentication failed.',
      };
    }

    // 2. Offline local cache fallback (strictly device-local; no external Firebase fallback)
    final all = await getAllTechnicians();
    final tech = all.cast<TechnicianModel?>().firstWhere(
          (t) =>
              (t!.mobileNumber == cleanId ||
                  t.email.toLowerCase() == cleanId ||
                  t.displayId.toLowerCase() == cleanId) &&
              t.passwordHash == hash,
          orElse: () => null,
        );

    if (tech != null) {
      await setCurrentSession(tech);
      return {'success': true, 'technician': tech};
    } else {
      return {
        'success': false,
        'message': 'Invalid credentials or FIXORA backend unavailable.'
      };
    }
  }

  static Future<Map<String, dynamic>> registerTechnician(
    TechnicianModel newTech, {
    String? rawPassword,
  }) async {
    // 1. Authoritative Registration: FIXORA Independent FastAPI Backend
    final backendPayload = {
      'email': newTech.email,
      'phone_number': newTech.mobileNumber,
      'password': rawPassword ?? newTech.passwordHash,
      'full_name': newTech.fullName,
      'business_name': newTech.specializations.isNotEmpty
          ? newTech.specializations.join(', ')
          : 'Fixora Expert',
      'trade_license_number':
          newTech.documents['tradeLicence']?['name'] ?? 'LIC-DEFAULT-2026',
      'id_proof_type': 'aadhaar',
      'experience_years': 5.0,
      'operating_city': newTech.serviceArea['city'] ?? 'Chennai',
      'service_radius_km': newTech.serviceRadiusKm.toDouble(),
      'current_latitude': newTech.latitude,
      'current_longitude': newTech.longitude,
    };

    final backendRes = await FixoraApiClient.registerProvider(backendPayload);
    if (backendRes['success'] != true) {
      return {
        'success': false,
        'message': backendRes['message'] ??
            'Registration failed. Ensure FIXORA backend is reachable.',
      };
    }

    final registeredTech = backendRes['userId'] != null
        ? newTech.copyWith(id: 'TECH-${backendRes['userId']}')
        : newTech;

    // Best-effort initial skill capability registration
    final initSlugs = mapSpecializationsToSlugs(registeredTech.specializations);
    if (initSlugs.isNotEmpty) {
      await FixoraApiClient.updateCapabilities(initSlugs);
    }

    // 2. Persist locally on device for offline display (NO external Firebase write)
    final all = await getAllTechnicians();
    all.removeWhere((t) =>
        t.mobileNumber == registeredTech.mobileNumber ||
        t.email.toLowerCase() == registeredTech.email.toLowerCase());
    all.add(registeredTech);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _techniciansKey,
      jsonEncode(all.map((t) => t.toJson()).toList()),
    );
    await setCurrentSession(registeredTech);

    return {'success': true, 'technician': registeredTech};
  }

  static Future<Map<String, dynamic>> updateProfile(
      TechnicianModel updated) async {
    final now = DateTime.now().toIso8601String();
    final withTimestamp = updated.copyWith(updatedAt: now);

    // 1. Primary: Sync to FIXORA Backend when authenticated
    final token = await FixoraApiClient.getToken();
    if (token != null && token.isNotEmpty) {
      final res = await FixoraApiClient.updateProviderProfileDetailed({
        'full_name': withTimestamp.fullName,
        'phone_number': withTimestamp.mobileNumber,
        'operating_city': withTimestamp.serviceArea['city'] ?? withTimestamp.serviceAreaLocality,
        'service_radius_km': withTimestamp.serviceRadiusKm.toDouble(),
        'current_latitude': withTimestamp.latitude,
        'current_longitude': withTimestamp.longitude,
      });
      if (res['success'] != true) {
        return {
          'success': false,
          'message': res['message'] ?? 'Failed to update profile on backend.',
        };
      }
      final capSlugs = mapSpecializationsToSlugs(withTimestamp.specializations);
      if (capSlugs.isNotEmpty) {
        await FixoraApiClient.updateCapabilities(capSlugs);
      }
    }

    await setCurrentSession(withTimestamp);
    await AuthService.updateActiveSessionTechnician(withTimestamp);

    // Sync to all technicians cache
    final all = await getAllTechnicians();
    final index = all.indexWhere((t) => t.id == withTimestamp.id);
    if (index != -1) {
      all[index] = withTimestamp;
    } else {
      all.add(withTimestamp);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _techniciansKey,
      jsonEncode(all.map((t) => t.toJson()).toList()),
    );

    return {'success': true, 'technician': withTimestamp};
  }
}
