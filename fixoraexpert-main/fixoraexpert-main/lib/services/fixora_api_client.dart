import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FixoraApiClient {
  static const String _tokenKey = '@fixora_jwt_access_token';
  static const String _envBaseUrl = String.fromEnvironment('FIXORA_API_URL');

  /// Resolves the FIXORA FastAPI backend base URL dynamically.
  /// Can be overridden via `--dart-define=FIXORA_API_URL=...` for physical devices.
  /// 10.0.2.2 connects Android Emulator to host machine on port 8000.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://localhost:8000/api/v1';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:8000/api/v1';
    } catch (_) {}
    return 'http://127.0.0.1:8000/api/v1';
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  static Future<http.Response> get(String endpoint) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl$endpoint');
    return await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
  }

  static Future<http.Response> post(String endpoint, Map<String, dynamic> body) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl$endpoint');
    return await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> put(String endpoint, Map<String, dynamic> body) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl$endpoint');
    return await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
  }

  /// Authenticate technician with FIXORA FastAPI Backend
  static Future<Map<String, dynamic>> loginProvider({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await post('/auth/provider/login', {
        'username': identifier.trim(),
        'password': password,
      }).timeout(const Duration(seconds: 8));

      final Map<String, dynamic> body = _tryDecode(response.body);

      if (response.statusCode == 200 && body['success'] == true) {
        final data = body['data'];
        final token = data['access_token'] as String;
        await saveToken(token);
        return {
          'success': true,
          'token': token,
          'userId': data['user_id'],
          'role': data['role'],
          'email': data['email'],
          'fullName': data['full_name'],
        };
      } else {
        return {
          'success': false,
          'message': _extractError(body, response.statusCode, 'Authentication failed.'),
        };
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] Backend login connection note: $e');
      return {
        'success': false,
        'message': 'Cannot reach backend server. Checking local cache...',
        'networkError': true,
      };
    }
  }

  static Map<String, dynamic> _tryDecode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return <String, dynamic>{};
  }

  static String _extractError(
      Map<String, dynamic> body, int statusCode, String fallback) {
    if (body['details'] is List && (body['details'] as List).isNotEmpty) {
      final first = (body['details'] as List).first;
      if (first is Map && first['msg'] is String) {
        return (first['msg'] as String).replaceFirst('Value error, ', '');
      }
    }
    final detail = body['detail'] ?? body['message'];
    if (detail is String && detail.isNotEmpty) return detail;
    return '$fallback ($statusCode)';
  }

  /// Register technician with FIXORA FastAPI Backend
  static Future<Map<String, dynamic>> registerProvider(Map<String, dynamic> payload) async {
    try {
      final response = await post('/auth/provider/register', payload)
          .timeout(const Duration(seconds: 8));

      final Map<String, dynamic> body = _tryDecode(response.body);

      if (response.statusCode == 201 && body['success'] == true) {
        final data = body['data'];
        final token = data['access_token'] as String;
        await saveToken(token);
        return {
          'success': true,
          'token': token,
          'userId': data['user_id'],
          'role': data['role'],
          'email': data['email'],
          'fullName': data['full_name'],
        };
      } else if (response.statusCode == 409) {
        return {
          'success': false,
          'message': _extractError(
            body,
            response.statusCode,
            'An expert account with this email or phone number already exists.',
          ),
        };
      } else {
        return {
          'success': false,
          'message': _extractError(body, response.statusCode, 'Registration failed.'),
        };
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] Backend registration connection note: $e');
      return {
        'success': false,
        'message': 'Cannot reach backend server. Falling back to local offline mode...',
        'networkError': true,
      };
    }
  }

  /// Fetch authenticated user + nested provider_profile via GET /users/me
  static Future<Map<String, dynamic>?> fetchCurrentUserProfile() async {
    try {
      final token = await getToken();
      if (token == null || token.isEmpty) return null;
      final response = await get('/users/me').timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final body = _tryDecode(response.body);
        if (body['success'] == true && body['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(body['data'] as Map<String, dynamic>);
        }
      } else if (response.statusCode == 401) {
        await clearToken();
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchCurrentUserProfile note: $e');
    }
    return null;
  }

  /// Fetch provider service capabilities
  static Future<List<Map<String, dynamic>>> fetchCapabilities() async {
    try {
      final response = await get('/provider/capabilities')
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final body = _tryDecode(response.body);
        if (body['success'] == true && body['data'] is List) {
          return List<Map<String, dynamic>>.from(body['data'] as List);
        }
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchCapabilities note: $e');
    }
    return [];
  }

  /// Update provider service capabilities from service slugs
  static Future<Map<String, dynamic>> updateCapabilities(
      List<String> serviceSlugs) async {
    try {
      final response = await put('/provider/capabilities', {
        'service_slugs': serviceSlugs,
      }).timeout(const Duration(seconds: 6));
      final body = _tryDecode(response.body);
      if (response.statusCode == 200 && body['success'] == true) {
        return {'success': true, 'data': body['data']};
      }
      return {
        'success': false,
        'message': _extractError(body, response.statusCode, 'Failed to update skills.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Network error updating skills.', 'networkError': true};
    }
  }

  /// Update provider operational profile on FIXORA Backend with error details
  static Future<Map<String, dynamic>> updateProviderProfileDetailed(
      Map<String, dynamic> payload) async {
    try {
      final response = await put('/users/provider/profile', payload)
          .timeout(const Duration(seconds: 6));
      final body = _tryDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': body['data']};
      }
      return {
        'success': false,
        'message': _extractError(body, response.statusCode, 'Profile update failed.'),
      };
    } catch (e) {
      debugPrint('[FixoraApiClient] Update provider profile note: $e');
      return {
        'success': false,
        'message': 'Network error updating profile.',
        'networkError': true,
      };
    }
  }

  /// Update provider operational profile on FIXORA Backend
  static Future<bool> updateProviderProfile(Map<String, dynamic> payload) async {
    final res = await updateProviderProfileDetailed(payload);
    return res['success'] == true;
  }

  // ===========================================================================
  // MODULE 3: PROVIDER OPERATIONS & FULFILMENT API CLIENT
  // ===========================================================================

  /// Toggle technician online / offline availability in FIXORA database with error details
  static Future<Map<String, dynamic>> setAvailabilityDetailed(bool isOnline) async {
    try {
      final response = await put('/provider/availability', {'is_online': isOnline})
          .timeout(const Duration(seconds: 6));
      final body = _tryDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': body['data']};
      }
      return {
        'success': false,
        'message': _extractError(body, response.statusCode, 'Could not update availability.'),
      };
    } catch (e) {
      debugPrint('[FixoraApiClient] setAvailability note: $e');
      return {
        'success': false,
        'message': 'Network error updating availability.',
        'networkError': true,
      };
    }
  }

  /// Toggle technician online / offline availability in FIXORA database
  static Future<bool> setAvailability(bool isOnline) async {
    final res = await setAvailabilityDetailed(isOnline);
    return res['success'] == true;
  }

  /// Update operating locality and geofence radius on FIXORA backend with error details
  static Future<Map<String, dynamic>> updateServiceAreaDetailed({
    required String locality,
    required int radiusKm,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final payload = {
        'operating_city': locality,
        'service_radius_km': radiusKm.toDouble(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      };
      final response = await put('/provider/service-area', payload)
          .timeout(const Duration(seconds: 6));
      final body = _tryDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': body['data']};
      }
      return {
        'success': false,
        'message': _extractError(body, response.statusCode, 'Failed to update service area.'),
      };
    } catch (e) {
      debugPrint('[FixoraApiClient] updateServiceArea note: $e');
      return {
        'success': false,
        'message': 'Network error updating service area.',
        'networkError': true,
      };
    }
  }

  /// Update operating locality and geofence radius on FIXORA backend
  static Future<bool> updateServiceArea({
    required String locality,
    required int radiusKm,
    double? latitude,
    double? longitude,
  }) async {
    final res = await updateServiceAreaDetailed(
      locality: locality,
      radiusKm: radiusKm,
      latitude: latitude,
      longitude: longitude,
    );
    return res['success'] == true;
  }

  /// Fetch real-time provider dashboard operational statistics
  static Future<Map<String, dynamic>?> fetchDashboardMetrics() async {
    try {
      final response = await get('/provider/dashboard')
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] != null) {
          return Map<String, dynamic>.from(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchDashboardMetrics note: $e');
    }
    return null;
  }

  static Future<Map<String, dynamic>> fetchAvailableRequestsDetailed(
      {int limit = 50}) async {
    try {
      final response = await get('/provider/bookings/requests?limit=$limit')
          .timeout(const Duration(seconds: 8));
      final body = _tryDecode(response.body);
      if (response.statusCode == 200 && body['success'] == true && body['data'] is List) {
        return {
          'success': true,
          'items': List<Map<String, dynamic>>.from(body['data'] as List),
        };
      }
      return {
        'success': false,
        'items': <Map<String, dynamic>>[],
        'message': _extractError(body, response.statusCode, 'Failed to fetch requests.'),
      };
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchAvailableRequests note: $e');
      return {'success': false, 'items': <Map<String, dynamic>>[], 'networkError': true};
    }
  }

  /// Stream incoming unassigned service requests eligible for technician acceptance
  static Future<List<Map<String, dynamic>>> fetchAvailableRequests({int limit = 50}) async {
    final res = await fetchAvailableRequestsDetailed(limit: limit);
    return List<Map<String, dynamic>>.from(res['items'] as List);
  }

  static Future<Map<String, dynamic>> fetchActiveBookingsDetailed() async {
    try {
      final response = await get('/provider/bookings/active')
          .timeout(const Duration(seconds: 8));
      final body = _tryDecode(response.body);
      if (response.statusCode == 200 && body['success'] == true && body['data'] is List) {
        return {
          'success': true,
          'items': List<Map<String, dynamic>>.from(body['data'] as List),
        };
      }
      return {'success': false, 'items': <Map<String, dynamic>>[]};
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchActiveBookings note: $e');
      return {'success': false, 'items': <Map<String, dynamic>>[], 'networkError': true};
    }
  }

  /// Fetch in-flight bookings assigned to this technician
  static Future<List<Map<String, dynamic>>> fetchActiveBookings() async {
    final res = await fetchActiveBookingsDetailed();
    return List<Map<String, dynamic>>.from(res['items'] as List);
  }

  static Future<Map<String, dynamic>> fetchBookingHistoryDetailed() async {
    try {
      final response = await get('/provider/bookings/history')
          .timeout(const Duration(seconds: 8));
      final body = _tryDecode(response.body);
      if (response.statusCode == 200 && body['success'] == true && body['data'] is List) {
        return {
          'success': true,
          'items': List<Map<String, dynamic>>.from(body['data'] as List),
        };
      }
      return {'success': false, 'items': <Map<String, dynamic>>[]};
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchBookingHistory note: $e');
      return {'success': false, 'items': <Map<String, dynamic>>[], 'networkError': true};
    }
  }

  /// Fetch historical completed jobs for this technician
  static Future<List<Map<String, dynamic>>> fetchBookingHistory() async {
    final res = await fetchBookingHistoryDetailed();
    return List<Map<String, dynamic>>.from(res['items'] as List);
  }

  /// Retrieve full details for a specific booking
  static Future<Map<String, dynamic>?> fetchBookingDetail(String identifier) async {
    try {
      final response = await get('/provider/bookings/$identifier')
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] != null) {
          return Map<String, dynamic>.from(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchBookingDetail note: $e');
    }
    return null;
  }

  /// Atomically accept a service job on the FIXORA backend
  static Future<Map<String, dynamic>> acceptJob(String identifier) async {
    try {
      final response = await post('/provider/bookings/$identifier/accept', {})
          .timeout(const Duration(seconds: 8));
      final body = jsonDecode(response.body);
      if (response.statusCode == 200 && body['success'] == true) {
        return {
          'success': true,
          'message': body['message'] ?? 'Job accepted successfully!',
          'data': body['data'],
        };
      } else if (response.statusCode == 409) {
        return {
          'success': false,
          'message': body['detail'] ?? 'This booking has already been accepted by another provider.',
        };
      } else {
        return {
          'success': false,
          'message': body['detail'] ?? body['message'] ?? 'Could not accept job.',
        };
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] acceptJob note: $e');
      return {
        'success': false,
        'message': 'Network error: Unable to reach FIXORA backend server.',
      };
    }
  }

  /// Decline an incoming service request with reason logging
  static Future<Map<String, dynamic>> declineJob(String identifier, {String? reason}) async {
    try {
      final response = await post(
        '/provider/bookings/$identifier/decline',
        {'reason': reason ?? 'Declined by provider'},
      ).timeout(const Duration(seconds: 8));
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Job declined.'};
      } else {
        return {
          'success': false,
          'message': body['detail'] ?? 'Could not decline job.',
        };
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] declineJob note: $e');
      return {'success': false, 'message': 'Network error: Unable to decline job.'};
    }
  }

  /// Advance booking lifecycle status sequentially
  static Future<Map<String, dynamic>> updateJobStatus(
    String identifier,
    String newStatus, {
    String? notes,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final payload = {
        'status': newStatus.toLowerCase(),
        if (notes != null) 'notes': notes,
        if (latitude != null) 'current_latitude': latitude,
        if (longitude != null) 'current_longitude': longitude,
      };
      final response = await put('/provider/bookings/$identifier/status', payload)
          .timeout(const Duration(seconds: 8));
      final body = jsonDecode(response.body);
      if (response.statusCode == 200 && body['success'] == true) {
        return {
          'success': true,
          'message': body['message'] ?? 'Status updated successfully.',
          'data': body['data'],
        };
      } else {
        return {
          'success': false,
          'message': body['detail'] ?? body['message'] ?? 'Failed to update job status.',
        };
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] updateJobStatus note: $e');
      return {
        'success': false,
        'message': 'Network error updating job status.',
      };
    }
  }

  /// Finalize service delivery and complete job
  static Future<Map<String, dynamic>> completeJob(
    String identifier, {
    double? finalPrice,
    String? notes,
  }) async {
    try {
      final payload = {
        if (finalPrice != null) 'final_price': finalPrice,
        if (notes != null) 'completion_notes': notes,
      };
      final response = await post('/provider/bookings/$identifier/complete', payload)
          .timeout(const Duration(seconds: 8));
      final body = jsonDecode(response.body);
      if (response.statusCode == 200 && body['success'] == true) {
        return {
          'success': true,
          'message': body['message'] ?? 'Job completed and billed!',
          'data': body['data'],
        };
      } else {
        return {
          'success': false,
          'message': body['detail'] ?? body['message'] ?? 'Failed to complete job.',
        };
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] completeJob note: $e');
      return {
        'success': false,
        'message': 'Network error completing job.',
      };
    }
  }

  /// Retrieve AI/ML matching system metrics for analytics
  static Future<Map<String, dynamic>?> fetchMatchingMetrics() async {
    try {
      final response = await get('/matching/metrics').timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchMatchingMetrics note: $e');
    }
    return null;
  }
}
