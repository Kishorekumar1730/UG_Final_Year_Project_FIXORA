import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_session_model.dart';
import '../models/technician_model.dart';
import '../models/customer_model.dart';
import '../core/utils/crypto_util.dart';
import 'technician_service.dart';
import 'job_service.dart';
import 'fixora_api_client.dart';

class AuthService {
  static const String _authSessionKey = '@fixora_persistent_auth_session_v2';
  static const String _customersKey = '@fixora_customers_v2';
  static const String _lastActiveRoleKey = '@fixora_last_active_role_v2';

  // In-memory cache for ultra-fast startup checks
  static AuthSessionModel? _cachedSession;
  static bool? _cachedIsValid;

  static AuthSessionModel? get currentSession => _cachedSession;
  static bool get hasActiveSessionSync =>
      _cachedSession != null && !_cachedSession!.isExpired;

  // Initial customer accounts (Requirement 9: support both Customer and Technician)
  static final List<CustomerModel> initialCustomers = [
    CustomerModel(
      id: 'CUST-3041',
      fullName: 'Marcus Vance',
      email: 'marcus.vance@gmail.com',
      mobileNumber: '9840123456',
      passwordHash: CryptoUtil.hashPassword('user123'),
      address: 'Plot 4B, Phase 2, Metro Industrial Area, Sector 48, Chennai',
      rating: 4.9,
      createdAt:
          DateTime.now().subtract(const Duration(days: 60)).toIso8601String(),
    ),
    CustomerModel(
      id: 'CUST-3042',
      fullName: 'Deepa Krishnan',
      email: 'deepa.krishnan@gmail.com',
      mobileNumber: '9840234567',
      passwordHash: CryptoUtil.hashPassword('user123'),
      address: 'Door 18, 5th Main Road, Sector 49, Anna Nagar West, Chennai',
      rating: 4.8,
      createdAt:
          DateTime.now().subtract(const Duration(days: 45)).toIso8601String(),
    ),
  ];

  /// Checks if there is a currently valid, unexpired persistent session
  /// Called upon app launch, browser reload, and cold start.
  static Future<bool> isSessionValid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_authSessionKey);

      if (raw == null || raw.trim().isEmpty) {
        _cachedSession = null;
        _cachedIsValid = false;
        return false;
      }

      final sessionMap = jsonDecode(raw);
      final session = AuthSessionModel.fromJson(sessionMap);

      // 1. Check expiration date (e.g. 30 days)
      if (session.isExpired) {
        debugPrint(
            '[AuthService] Session expired at ${session.expiresAt}. Purging session.');
        await logout();
        return false;
      }

      // 2. Validate cryptographic token integrity (HMAC-SHA256 signature)
      final payload = CryptoUtil.verifyAuthToken(session.token);
      if (payload == null) {
        // Automatic token refresh if session is not expired (Requirement 3 & 6)
        if (!session.isExpired && session.userId.isNotEmpty) {
          debugPrint(
              '[AuthService] Refreshing session token automatically for ${session.userId}...');
          final refreshedToken = CryptoUtil.generateAuthToken(
            userId: session.userId,
            role: session.role,
            expiresAt: session.expiresAt,
          );
          final refreshedSession = AuthSessionModel(
            token: refreshedToken,
            userId: session.userId,
            role: session.role,
            displayName: session.displayName,
            email: session.email,
            mobileNumber: session.mobileNumber,
            expiresAt: session.expiresAt,
            createdAt: session.createdAt,
            rememberMe: session.rememberMe,
            userData: session.userData,
          );
          await saveSession(refreshedSession);
          _cachedSession = refreshedSession;
        } else {
          debugPrint(
              '[AuthService] Invalid or expired token. Purging session.');
          await logout();
          return false;
        }
      } else {
        _cachedSession = session;
      }

      // 3. Verify JWT token against backend when present
      final apiToken = await FixoraApiClient.getToken();
      if (apiToken != null && apiToken.isNotEmpty) {
        final remoteUser = await FixoraApiClient.fetchCurrentUserProfile();
        if (remoteUser == null) {
          final stillHasToken = await FixoraApiClient.getToken();
          if (stillHasToken == null) {
            await logout();
            return false;
          }
        } else {
          await TechnicianService.getCurrentSession(forceRemote: true);
        }
      }

      // 4. Restore in-memory session and user services
      _cachedIsValid = true;
      final active = _cachedSession ?? session;

      if (active.role == 'technician') {
        if (TechnicianService.currentSessionSync != null) {
          await updateActiveSessionTechnician(TechnicianService.currentSessionSync!);
        } else if (active.userData != null) {
          final tech = TechnicianModel.fromJson(active.userData!);
          await TechnicianService.setCurrentSession(tech);
        } else {
          await TechnicianService.getCurrentSession();
        }
      }

      debugPrint(
          '[AuthService] Persistent session validated for ${active.displayName} (${active.role}). Direct Home unlock active.');
      return true;
    } catch (e) {
      debugPrint('[AuthService] Error validating session: $e');
      _cachedSession = null;
      _cachedIsValid = false;
      return false;
    }
  }

  /// Unified Login: Handles both Technician and Customer credentials with persistent session saving
  static Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final cleanId = identifier.trim().toLowerCase();
    final hash = CryptoUtil.hashPassword(password);

    // -------------------------------------------------------------
    // 1. Attempt Technician Login
    // -------------------------------------------------------------
    final techRes = await TechnicianService.loginTechnician(
      identifier: identifier,
      password: password,
    );

    if (techRes['success'] == true &&
        techRes['technician'] is TechnicianModel) {
      final tech = techRes['technician'] as TechnicianModel;

      // Generate 30 days secure cryptographic token
      final expiresAt = rememberMe
          ? DateTime.now().add(const Duration(days: 30))
          : DateTime.now().add(const Duration(hours: 12));

      final token = CryptoUtil.generateAuthToken(
        userId: tech.id,
        role: 'technician',
        expiresAt: expiresAt,
      );

      final session = AuthSessionModel(
        token: token,
        userId: tech.id,
        role: 'technician',
        displayName: tech.fullName,
        email: tech.email,
        mobileNumber: tech.mobileNumber,
        expiresAt: expiresAt,
        createdAt: DateTime.now(),
        rememberMe: rememberMe,
        userData: tech.toJson(),
      );

      await saveSession(session);
      return {
        'success': true,
        'role': 'technician',
        'technician': tech,
        'session': session,
      };
    }

    // -------------------------------------------------------------
    // 2. Attempt Customer Login (Requirement 9)
    // -------------------------------------------------------------
    final customer = await _findCustomer(cleanId, hash);
    if (customer != null) {
      final expiresAt = rememberMe
          ? DateTime.now().add(const Duration(days: 30))
          : DateTime.now().add(const Duration(hours: 12));

      final token = CryptoUtil.generateAuthToken(
        userId: customer.id,
        role: 'customer',
        expiresAt: expiresAt,
      );

      final session = AuthSessionModel(
        token: token,
        userId: customer.id,
        role: 'customer',
        displayName: customer.fullName,
        email: customer.email,
        mobileNumber: customer.mobileNumber,
        expiresAt: expiresAt,
        createdAt: DateTime.now(),
        rememberMe: rememberMe,
        userData: customer.toJson(),
      );

      await saveSession(session);
      return {
        'success': true,
        'role': 'customer',
        'customer': customer,
        'session': session,
      };
    }

    return {
      'success': false,
      'message': techRes['message'] ??
          'Invalid credentials. Please verify your email/phone and password.',
    };
  }

  /// Securely stores session in persistent storage (and web storage if web)
  static Future<void> saveSession(AuthSessionModel session) async {
    _cachedSession = session;
    _cachedIsValid = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_authSessionKey, jsonEncode(session.toJson()));
    await prefs.setString(_lastActiveRoleKey, session.role);
    debugPrint(
        '[AuthService] Persistent authentication session securely saved for ${session.userId}.');
  }

  /// Updates active authenticated technician session data without changing session tokens
  static Future<void> updateActiveSessionTechnician(
      TechnicianModel updatedTech) async {
    final current = _cachedSession;
    if (current == null) return;
    final updatedSession = AuthSessionModel(
      token: current.token,
      userId: updatedTech.id,
      role: 'technician',
      displayName: updatedTech.fullName,
      email: updatedTech.email,
      mobileNumber: updatedTech.mobileNumber,
      expiresAt: current.expiresAt,
      createdAt: current.createdAt,
      rememberMe: current.rememberMe,
      userData: updatedTech.toJson(),
    );
    await saveSession(updatedSession);
  }

  /// Clears the authentication session and all stored security tokens
  static Future<void> logout({bool clearTechnician = true}) async {
    _cachedSession = null;
    _cachedIsValid = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authSessionKey);
    await prefs.remove(_lastActiveRoleKey);

    // Clear technician session state and job caches without recursion
    if (clearTechnician) {
      await TechnicianService.clearCurrentSession(notifyAuth: false);
    }
    await JobService.clearCaches();

    await FixoraApiClient.clearToken();

    debugPrint(
        '[AuthService] Authentication session cleared successfully. User logged out.');
  }

  // --------------------------------------------------------------------------
  // Customer Helpers
  // --------------------------------------------------------------------------
  static Future<List<CustomerModel>> getAllCustomers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customersKey);
    if (raw == null) {
      await prefs.setString(
        _customersKey,
        jsonEncode(initialCustomers.map((c) => c.toJson()).toList()),
      );
      return initialCustomers;
    }
    final List<dynamic> list = jsonDecode(raw);
    return list.map((item) => CustomerModel.fromJson(item)).toList();
  }

  static Future<CustomerModel?> _findCustomer(
      String cleanId, String hash) async {
    final all = await getAllCustomers();
    for (final c in all) {
      if ((c.email.toLowerCase() == cleanId || c.mobileNumber == cleanId) &&
          c.passwordHash == hash) {
        return c;
      }
    }
    return null;
  }
}
