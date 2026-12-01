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

      final Map<String, dynamic> body = jsonDecode(response.body);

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
          'message': body['detail'] ?? body['message'] ?? 'Authentication failed.',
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

  /// Register technician with FIXORA FastAPI Backend
  static Future<Map<String, dynamic>> registerProvider(Map<String, dynamic> payload) async {
    try {
      final response = await post('/auth/provider/register', payload)
          .timeout(const Duration(seconds: 8));

      final Map<String, dynamic> body = jsonDecode(response.body);

      if (response.statusCode == 201 && body['success'] == true) {
        final data = body['data'];
        final token = data['access_token'] as String;
        await saveToken(token);
        return {
          'success': true,
          'token': token,
          'userId': data['user_id'],
          'role': data['role'],
        };
      } else if (response.statusCode == 409) {
        return {
          'success': false,
          'message': body['detail'] ?? 'An expert account with this email or phone number already exists.',
        };
      } else {
        return {
          'success': false,
          'message': body['detail'] ?? body['message'] ?? 'Registration failed.',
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

  /// Update provider operational profile on FIXORA Backend
  static Future<bool> updateProviderProfile(Map<String, dynamic> payload) async {
    try {
      final response = await put('/users/provider/profile', payload)
          .timeout(const Duration(seconds: 6));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[FixoraApiClient] Update provider profile note: $e');
      return false;
    }
  }

  // ===========================================================================
  // MODULE 3: PROVIDER OPERATIONS & FULFILMENT API CLIENT
  // ===========================================================================

  /// Toggle technician online / offline availability in FIXORA database
  static Future<bool> setAvailability(bool isOnline) async {
    try {
      final response = await put('/provider/availability', {'is_online': isOnline})
          .timeout(const Duration(seconds: 6));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[FixoraApiClient] setAvailability note: $e');
      return false;
    }
  }

  /// Update operating locality and geofence radius on FIXORA backend
  static Future<bool> updateServiceArea({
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
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[FixoraApiClient] updateServiceArea note: $e');
      return false;
    }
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

  /// Stream incoming unassigned service requests eligible for technician acceptance
  static Future<List<Map<String, dynamic>>> fetchAvailableRequests({int limit = 50}) async {
    try {
      final response = await get('/provider/bookings/requests?limit=$limit')
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] is List) {
          return List<Map<String, dynamic>>.from(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchAvailableRequests note: $e');
    }
    return [];
  }

  /// Fetch in-flight bookings assigned to this technician
  static Future<List<Map<String, dynamic>>> fetchActiveBookings() async {
    try {
      final response = await get('/provider/bookings/active')
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] is List) {
          return List<Map<String, dynamic>>.from(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchActiveBookings note: $e');
    }
    return [];
  }

  /// Fetch historical completed jobs for this technician
  static Future<List<Map<String, dynamic>>> fetchBookingHistory() async {
    try {
      final response = await get('/provider/bookings/history')
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] is List) {
          return List<Map<String, dynamic>>.from(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[FixoraApiClient] fetchBookingHistory note: $e');
    }
    return [];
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
