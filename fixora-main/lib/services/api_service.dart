import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/globals.dart';
import '../screens/login_screen.dart';

class ApiService {
  static const String _envBaseUrl = String.fromEnvironment('FIXORA_API_URL');

  /// Resolves the FIXORA FastAPI backend base URL based on runtime environment.
  /// Can be overridden via `--dart-define=FIXORA_API_URL=...` for physical devices.
  /// Android Emulator accesses host via 10.0.2.2; Web and desktop use localhost/127.0.0.1.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://localhost:8000/api/v1';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:8000/api/v1';
    } catch (_) {}
    return 'http://127.0.0.1:8000/api/v1';
  }

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Helper method to get the token
  Future<String?> getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  bool _isPublicAuthEndpoint(String endpoint) {
    return endpoint == '/auth/customer/login' ||
        endpoint == '/auth/provider/login' ||
        endpoint == '/auth/login' ||
        endpoint == '/auth/customer/register' ||
        endpoint == '/auth/provider/register';
  }

  Future<http.Response> _sendRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    bool handleUnauthorized = true,
  }) async {
    final isPublicAuth = _isPublicAuthEndpoint(endpoint);
    final token = isPublicAuth ? null : await getToken();
    final uri = Uri.parse('$baseUrl$endpoint');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    late final http.Response response;
    if (method == 'GET') {
      response = await http.get(uri, headers: headers);
    } else if (method == 'POST') {
      response = await http.post(uri, headers: headers, body: jsonEncode(body ?? {}));
    } else if (method == 'PUT') {
      response = await http.put(uri, headers: headers, body: jsonEncode(body ?? {}));
    } else {
      throw ArgumentError('Unsupported HTTP method: $method');
    }

    if (response.statusCode == 401 && handleUnauthorized && !endpoint.startsWith('/auth/')) {
      await _handleUnauthorized();
    }
    return response;
  }

  // Generic GET request
  Future<http.Response> get(String endpoint) => _sendRequest('GET', endpoint);

  // Generic POST request
  Future<http.Response> post(String endpoint, Map<String, dynamic> body) =>
      _sendRequest('POST', endpoint, body: body);

  // Generic PUT request
  Future<http.Response> put(String endpoint, Map<String, dynamic> body) =>
      _sendRequest('PUT', endpoint, body: body);

  Future<void> _handleUnauthorized() async {
    await logout();
    if (navigatorKey.currentContext != null) {
      final context = navigatorKey.currentContext!;
      if (!context.mounted) return;
      final role = Provider.of<AppState>(context, listen: false).currentRole;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => LoginScreen(role: role)),
        (route) => false,
      );
    }
  }

  // Save auth data on login
  Future<void> saveAuthData(String token, String userId) async {
    await _storage.write(key: 'jwt_token', value: token);
    await _storage.write(key: 'user_id', value: userId);
  }

  // Logout
  Future<void> logout() async {
    await _storage.delete(key: 'jwt_token');
    await _storage.delete(key: 'user_id');
  }

  /// Fetch current authenticated user context from FIXORA FastAPI backend
  Future<Map<String, dynamic>?> fetchCurrentUser() async {
    try {
      final token = await getToken();
      if (token == null || token.isEmpty) return null;
      final resp = await _sendRequest('GET', '/auth/me', handleUnauthorized: false)
          .timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded['data'] is Map<String, dynamic>) {
          return decoded['data'] as Map<String, dynamic>;
        }
      } else if (resp.statusCode == 401) {
        await logout();
      }
    } catch (e) {
      debugPrint('[ApiService] Session verify notice: $e');
    }
    return null;
  }

  // ==========================================================================
  // Module 2: Service Discovery & Booking API Methods
  // ==========================================================================

  /// Fetch all active service categories from the FIXORA backend
  Future<List<Map<String, dynamic>>> fetchServiceCategories() async {
    try {
      final resp = await get('/services/categories');
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded['data'] is List) {
          return List<Map<String, dynamic>>.from(decoded['data']);
        }
      }
    } catch (e) {
      debugPrint('[ApiService] Error fetching categories: $e');
    }
    return [];
  }

  /// Search and filter service items from the FIXORA backend
  Future<List<Map<String, dynamic>>> fetchServiceItems({
    String? categorySlug,
    String? search,
    bool? isEmergency,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (categorySlug != null) queryParams['category_slug'] = categorySlug;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (isEmergency != null) queryParams['is_emergency'] = isEmergency.toString();

      final uri = Uri.parse('$baseUrl/services/items').replace(queryParameters: queryParams.isEmpty ? null : queryParams);
      final token = await getToken();
      final resp = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded['data'] is List) {
          return List<Map<String, dynamic>>.from(decoded['data']);
        }
      }
    } catch (e) {
      debugPrint('[ApiService] Error fetching service items: $e');
    }
    return [];
  }

  /// Submit a real customer booking to the FIXORA backend with structured error info
  Future<({bool success, Map<String, dynamic>? data, String? errorMessage})>
      submitBookingDetailed({
    int? serviceItemId,
    String? serviceSlug,
    required String pickupAddress,
    required double latitude,
    required double longitude,
    String? problemDescription,
    String bookingType = 'instant',
    String? scheduledTime,
    double? estimatedPrice,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (serviceItemId != null) 'service_item_id': serviceItemId,
        if (serviceSlug != null && serviceSlug.isNotEmpty)
          'service_slug': serviceSlug,
        'booking_type': bookingType,
        if (scheduledTime != null) 'scheduled_time': scheduledTime,
        'pickup_address': pickupAddress,
        'service_latitude': latitude,
        'service_longitude': longitude,
        if (problemDescription != null && problemDescription.isNotEmpty)
          'problem_description': problemDescription,
        if (estimatedPrice != null) 'estimated_price': estimatedPrice,
      };

      final resp =
          await post('/bookings', payload).timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(resp.body);
      if (resp.statusCode == 201 && decoded['data'] is Map<String, dynamic>) {
        return (
          success: true,
          data: decoded['data'] as Map<String, dynamic>,
          errorMessage: null,
        );
      }
      final detail = decoded['detail'] ?? decoded['message'];
      String msg = detail is String ? detail : 'Booking submission failed (${resp.statusCode}).';
      if (decoded['details'] is List && (decoded['details'] as List).isNotEmpty) {
        final first = (decoded['details'] as List).first;
        if (first is Map && first['msg'] is String) {
          msg = (first['msg'] as String).replaceFirst('Value error, ', '');
        }
      }
      debugPrint('[ApiService] Booking submission failed (${resp.statusCode}): $msg');
      return (success: false, data: null, errorMessage: msg);
    } catch (e) {
      debugPrint('[ApiService] Error submitting booking: $e');
      return (
        success: false,
        data: null,
        errorMessage: 'Unable to reach FIXORA server to create booking.',
      );
    }
  }

  /// Submit a real customer booking to the FIXORA backend
  Future<Map<String, dynamic>?> submitBooking({
    int? serviceItemId,
    required String serviceSlug,
    required String pickupAddress,
    required double latitude,
    required double longitude,
    String? problemDescription,
    String bookingType = 'instant',
    String? scheduledTime,
    double? estimatedPrice,
  }) async {
    final res = await submitBookingDetailed(
      serviceItemId: serviceItemId,
      serviceSlug: serviceSlug,
      pickupAddress: pickupAddress,
      latitude: latitude,
      longitude: longitude,
      problemDescription: problemDescription,
      bookingType: bookingType,
      scheduledTime: scheduledTime,
      estimatedPrice: estimatedPrice,
    );
    return res.data;
  }

  /// Fetch a single booking detail by ID or booking reference
  Future<Map<String, dynamic>?> fetchBookingDetail(String bookingIdOrRef) async {
    try {
      final resp = await get('/bookings/$bookingIdOrRef')
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded['data'] is Map<String, dynamic>) {
          return decoded['data'] as Map<String, dynamic>;
        }
      }
    } catch (e) {
      debugPrint('[ApiService] Error fetching booking detail: $e');
    }
    return null;
  }

  /// Update customer profile on backend with status and error reporting
  Future<({bool success, Map<String, dynamic>? data, String? errorMessage})>
      updateCustomerProfile(Map<String, dynamic> payload) async {
    try {
      final resp = await put('/users/customer/profile', payload)
          .timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(resp.body);
      if (resp.statusCode == 200) {
        return (
          success: true,
          data: decoded['data'] as Map<String, dynamic>?,
          errorMessage: null,
        );
      }
      final detail = decoded['detail'] ?? decoded['message'];
      String msg = detail is String ? detail : 'Profile update failed (${resp.statusCode}).';
      if (decoded['details'] is List && (decoded['details'] as List).isNotEmpty) {
        final first = (decoded['details'] as List).first;
        if (first is Map && first['msg'] is String) {
          msg = (first['msg'] as String).replaceFirst('Value error, ', '');
        }
      }
      return (success: false, data: null, errorMessage: msg);
    } catch (e) {
      debugPrint('[ApiService] Error updating customer profile: $e');
      return (
        success: false,
        data: null,
        errorMessage: 'Network error while updating profile.',
      );
    }
  }

  /// Retrieve authenticated customer's real bookings from the FIXORA backend
  Future<List<Map<String, dynamic>>> fetchCustomerBookings({String? status}) async {
    try {
      final endpoint = status != null ? '/bookings?status=$status' : '/bookings';
      final resp = await get(endpoint);
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded['data'] is List) {
          return List<Map<String, dynamic>>.from(decoded['data']);
        }
      }
    } catch (e) {
      debugPrint('[ApiService] Error fetching customer bookings: $e');
    }
    return [];
  }

  /// Cancel a booking via the FIXORA backend
  Future<bool> cancelBooking(String bookingIdOrRef, {String? reason}) async {
    try {
      final resp = await post('/bookings/$bookingIdOrRef/cancel', {
        'reason': reason ?? 'Customer requested cancellation',
      });
      return resp.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] Error cancelling booking: $e');
      return false;
    }
  }

  // =========================================================================
  // MODULE 4: AI/ML & PROVIDER MATCHING INTEGRATION
  // =========================================================================

  /// Request AI/ML recommended service providers based on spatial geofence & ML ranking
  Future<Map<String, dynamic>?> recommendProviders({
    required int serviceId,
    required double latitude,
    required double longitude,
    double maxRadiusKm = 25.0,
    int topK = 5,
  }) async {
    try {
      final resp = await post('/matching/recommend', {
        'service_id': serviceId,
        'customer_lat': latitude,
        'customer_lon': longitude,
        'max_radius_km': maxRadiusKm,
        'top_k': topK,
      });
      if (resp.statusCode == 200) {
        return jsonDecode(resp.body);
      }
    } catch (e) {
      debugPrint('[ApiService] Error in AI provider recommendation: $e');
    }
    return null;
  }

  /// Run AI matching engine on an existing pending booking
  Future<Map<String, dynamic>?> matchBookingWithProviders(
    String bookingIdOrRef, {
    int topK = 5,
  }) async {
    try {
      final resp = await post('/matching/bookings/$bookingIdOrRef/match?top_k=$topK', {});
      if (resp.statusCode == 200) {
        return jsonDecode(resp.body);
      }
    } catch (e) {
      debugPrint('[ApiService] Error matching booking with providers: $e');
    }
    return null;
  }

  /// Dispatch an AI matched provider to an unassigned booking
  Future<bool> dispatchMatchedProvider(
    String bookingIdOrRef, {
    required int providerId,
  }) async {
    try {
      final resp = await post('/matching/bookings/$bookingIdOrRef/dispatch', {
        'provider_id': providerId,
      });
      return resp.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] Error dispatching matched provider: $e');
      return false;
    }
  }

  /// Retrieve current AI model performance metrics
  Future<Map<String, dynamic>?> fetchMatchingModelMetrics() async {
    try {
      final resp = await get('/matching/metrics');
      if (resp.statusCode == 200) {
        return jsonDecode(resp.body);
      }
    } catch (e) {
      debugPrint('[ApiService] Error fetching matching metrics: $e');
    }
    return null;
  }
}
