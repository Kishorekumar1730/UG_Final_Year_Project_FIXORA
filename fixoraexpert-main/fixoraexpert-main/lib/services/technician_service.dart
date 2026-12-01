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

    final updated = current.copyWith(
      availabilityStatus: status,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await setCurrentSession(updated);

    // Sync to FIXORA Backend
    FixoraApiClient.setAvailability(status == 'AVAILABLE');
    FixoraApiClient.updateProviderProfile({
      'is_online': status == 'AVAILABLE',
    });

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

    // Sync to FIXORA Backend
    FixoraApiClient.updateServiceArea(
      locality: locality,
      radiusKm: radiusKm,
      latitude: latitude,
      longitude: longitude,
    );
    FixoraApiClient.updateProviderProfile({
      'operating_city': locality,
      'service_radius_km': radiusKm.toDouble(),
      if (latitude != null) 'current_latitude': latitude,
      if (longitude != null) 'current_longitude': longitude,
    });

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
      final all = await getAllTechnicians();
      var tech = all.cast<TechnicianModel?>().firstWhere(
            (t) =>
                t!.mobileNumber == cleanId ||
                t.email.toLowerCase() == cleanId ||
                t.displayId.toLowerCase() == cleanId,
            orElse: () => null,
          );

      if (tech == null) {
        tech = TechnicianModel(
          id: 'TECH-${backendRes['userId']}',
          displayId: 'FXR-0${backendRes['userId']}',
          fullName: backendRes['fullName'] ?? identifier.split('@')[0],
          mobileNumber: identifier.contains('@') ? '9876543210' : identifier,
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
        all.add(tech);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_techniciansKey, jsonEncode(all.map((t) => t.toJson()).toList()));
      }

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

    // Sync to FIXORA Backend
    FixoraApiClient.updateProviderProfile({
      'business_name': withTimestamp.fullName,
      'operating_city': withTimestamp.serviceArea['city'] ?? 'Chennai',
      'service_radius_km': withTimestamp.serviceRadiusKm.toDouble(),
      'current_latitude': withTimestamp.latitude,
      'current_longitude': withTimestamp.longitude,
    });

    return {'success': true, 'technician': withTimestamp};
  }
}
