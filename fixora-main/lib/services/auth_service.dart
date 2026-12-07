import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';
import 'api_service.dart';

class AuthResult {
  final bool isSuccess;
  final String? errorMessage;
  final UserModel? userModel;

  AuthResult({
    required this.isSuccess,
    this.errorMessage,
    this.userModel,
  });
}

/// Isolated Authentication Service for FIXORA Customer Booking App.
/// Communicates exclusively with the FIXORA-owned FastAPI backend REST API.
class AuthService {
  final ApiService _apiService = ApiService();

  String _extractErrorMessage(String responseBody, String fallback) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        if (decoded['details'] is List && (decoded['details'] as List).isNotEmpty) {
          final first = (decoded['details'] as List).first;
          if (first is Map && first['msg'] is String) {
            return (first['msg'] as String).replaceFirst('Value error, ', '');
          }
        }
        final detail = decoded['detail'] ?? decoded['message'];
        if (detail is String && detail.isNotEmpty) return detail;
      }
    } catch (_) {}
    return fallback;
  }

  /// Sign Up a new account strictly against FIXORA FastAPI Backend
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String location,
    required UserRole role,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    final cleanPhone = phone.trim();
    final cleanFullName = '$firstName $lastName'.trim();
    final cleanLocation = location.trim();

    try {
      final isProvider = role == UserRole.provider;
      final endpoint = isProvider
          ? '/auth/provider/register'
          : '/auth/customer/register';

      final Map<String, dynamic> payload = isProvider
          ? {
              'email': cleanEmail,
              'phone_number': cleanPhone,
              'password': password,
              'full_name': cleanFullName,
              'business_name': cleanFullName,
              'operating_city': cleanLocation.isNotEmpty ? cleanLocation : 'Chennai',
            }
          : {
              'email': cleanEmail,
              'phone_number': cleanPhone,
              'password': password,
              'full_name': cleanFullName,
              'preferred_language': 'en',
              'default_address': cleanLocation,
            };

      final response = await _apiService.post(endpoint, payload).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw Exception('Connection timed out reaching FIXORA backend'),
      );

      if (response.statusCode == 201) {
        final body = jsonDecode(response.body);
        final data = body['data'];
        final token = data['access_token'] as String;
        final userId = data['user_id'].toString();

        await _apiService.saveAuthData(token, userId);

        final userModel = UserModel(
          uid: userId,
          firstName: firstName.trim(),
          lastName: lastName.trim(),
          email: cleanEmail,
          phone: cleanPhone,
          location: cleanLocation,
          role: role,
          createdAt: DateTime.now(),
        );

        return AuthResult(isSuccess: true, userModel: userModel);
      } else if (response.statusCode == 409) {
        return AuthResult(
          isSuccess: false,
          errorMessage: _extractErrorMessage(
            response.body,
            'An account with this email or phone number already exists.',
          ),
        );
      } else {
        return AuthResult(
          isSuccess: false,
          errorMessage: _extractErrorMessage(
            response.body,
            'Registration failed. (${response.statusCode})',
          ),
        );
      }
    } catch (e) {
      debugPrint('[AuthService] FIXORA backend registration error: $e');
      return AuthResult(
        isSuccess: false,
        errorMessage: 'Cannot reach FIXORA backend server (${ApiService.baseUrl}). Ensure the backend is running.',
      );
    }
  }

  /// Sign In an existing user strictly against FIXORA FastAPI Backend
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required UserRole selectedRole,
  }) async {
    final cleanEmail = email.trim();

    try {
      final endpoint = selectedRole == UserRole.provider
          ? '/auth/provider/login'
          : '/auth/customer/login';

      final response = await _apiService.post(endpoint, {
        'username': cleanEmail,
        'password': password,
      }).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw Exception('Connection timed out reaching FIXORA backend'),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final data = body['data'];
        final token = data['access_token'] as String;
        final userId = data['user_id'].toString();
        final fullName = (data['full_name'] as String?) ?? cleanEmail.split('@')[0];
        final parts = fullName.split(' ');
        final firstName = parts.first;
        final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

        await _apiService.saveAuthData(token, userId);

        String resolvedPhone = '';
        String resolvedLocation = '';
        final profileData = await _apiService.fetchCurrentUser();
        if (profileData != null) {
          resolvedPhone = profileData['phone_number'] as String? ?? '';
          final custProf = profileData['customer_profile'];
          final provProf = profileData['provider_profile'];
          if (custProf is Map<String, dynamic>) {
            resolvedLocation = custProf['default_address'] as String? ?? '';
          } else if (provProf is Map<String, dynamic>) {
            resolvedLocation = provProf['operating_city'] as String? ?? '';
          }
        }

        final userModel = UserModel(
          uid: userId,
          firstName: firstName,
          lastName: lastName,
          email: cleanEmail,
          phone: resolvedPhone,
          location: resolvedLocation,
          role: selectedRole != UserRole.none ? selectedRole : UserRole.customer,
          createdAt: DateTime.now(),
        );

        return AuthResult(isSuccess: true, userModel: userModel);
      } else {
        return AuthResult(
          isSuccess: false,
          errorMessage: _extractErrorMessage(
            response.body,
            'Incorrect email/phone number or password.',
          ),
        );
      }
    } catch (e) {
      debugPrint('[AuthService] FIXORA backend login error: $e');
      return AuthResult(
        isSuccess: false,
        errorMessage: 'Cannot reach FIXORA backend server (${ApiService.baseUrl}). Ensure the backend is running.',
      );
    }
  }

  /// Password reset temporarily disabled during Firebase isolation until FIXORA backend endpoint is provisioned.
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    return AuthResult(
      isSuccess: false,
      errorMessage: 'Password reset is currently disabled while migrating to FIXORA backend authentication.',
    );
  }

  /// Sign Out current user (clears FIXORA JWT storage)
  Future<void> signOut() async {
    await _apiService.logout();
  }
}
