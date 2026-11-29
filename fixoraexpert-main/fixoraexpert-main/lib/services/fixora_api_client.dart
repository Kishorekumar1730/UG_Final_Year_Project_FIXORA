import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FixoraApiClient {
  static const String _tokenKey = '@fixora_jwt_access_token';

  /// Resolves the FIXORA FastAPI backend base URL dynamically.
  /// 10.0.2.2 connects Android Emulator to host machine on port 8000.
  static String get baseUrl {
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
}
