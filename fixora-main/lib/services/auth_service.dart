import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_database/firebase_database.dart';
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

class AuthService {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final ApiService _apiService = ApiService();

  // Realtime Database reference
  DatabaseReference get _usersRef => _database.ref('users');

  // Get current Firebase Auth user
  fb.User? get currentAuthUser => _auth.currentUser;

  /// Sign Up a new customer with FIXORA FastAPI Backend, with graceful offline fallback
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

    // 1. Primary: Authenticate through FIXORA Independent Backend REST API
    try {
      final endpoint = role == UserRole.provider
          ? '/auth/provider/register'
          : '/auth/customer/register';

      final payload = {
        'email': cleanEmail,
        'phone_number': cleanPhone,
        'password': password,
        'full_name': cleanFullName,
        'preferred_language': 'en',
        'default_address': location.trim(),
      };

      final response = await _apiService.post(endpoint, payload).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw Exception('Backend timeout'),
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
          location: location.trim(),
          role: role,
          createdAt: DateTime.now(),
        );

        return AuthResult(isSuccess: true, userModel: userModel);
      } else if (response.statusCode == 409) {
        final body = jsonDecode(response.body);
        return AuthResult(
          isSuccess: false,
          errorMessage: body['detail'] ?? 'An account with this email or phone number already exists.',
        );
      } else {
        final body = jsonDecode(response.body);
        return AuthResult(
          isSuccess: false,
          errorMessage: body['detail'] ?? 'Registration failed. (${response.statusCode})',
        );
      }
    } catch (e) {
      debugPrint('[AuthService] Primary backend registration notice: $e. Attempting Firebase fallback.');
    }

    // 2. Secondary Fallback: Firebase Authentication (Preserves legacy compatibility)
    fb.UserCredential? userCredential;
    try {
      userCredential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      ).timeout(const Duration(seconds: 15), onTimeout: () {
        throw Exception('Network request timed out during authentication.');
      });

      final String uid = userCredential.user!.uid;

      final userModel = UserModel(
        uid: uid,
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: cleanEmail,
        phone: cleanPhone,
        location: location.trim(),
        role: role,
        createdAt: DateTime.now(),
      );

      try {
        await _usersRef.child(uid).set(userModel.toMap()).timeout(const Duration(seconds: 15), onTimeout: () {
          throw Exception('Network request timed out while saving profile.');
        });
      } catch (databaseError) {
        await userCredential.user?.delete();
        return AuthResult(
          isSuccess: false,
          errorMessage: 'Failed to create user profile: ${databaseError.toString()}',
        );
      }

      return AuthResult(isSuccess: true, userModel: userModel);
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult(isSuccess: false, errorMessage: _handleFirebaseAuthError(e));
    } catch (e) {
      return AuthResult(isSuccess: false, errorMessage: _formatGenericError(e));
    }
  }

  /// Sign In an existing user with FIXORA FastAPI Backend, with graceful offline fallback
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required UserRole selectedRole,
  }) async {
    final cleanEmail = email.trim();

    // 1. Primary: Authenticate through FIXORA Independent Backend REST API
    try {
      final endpoint = selectedRole == UserRole.provider
          ? '/auth/provider/login'
          : '/auth/customer/login';

      final response = await _apiService.post(endpoint, {
        'username': cleanEmail,
        'password': password,
      }).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw Exception('Backend timeout'),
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

        final userModel = UserModel(
          uid: userId,
          firstName: firstName,
          lastName: lastName,
          email: cleanEmail,
          phone: '',
          location: '',
          role: selectedRole != UserRole.none ? selectedRole : UserRole.customer,
          createdAt: DateTime.now(),
        );

        return AuthResult(isSuccess: true, userModel: userModel);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        final body = jsonDecode(response.body);
        return AuthResult(
          isSuccess: false,
          errorMessage: body['detail'] ?? 'Invalid email or password.',
        );
      }
    } catch (e) {
      debugPrint('[AuthService] Primary backend login notice: $e. Attempting Firebase fallback.');
    }

    // 2. Secondary Fallback: Firebase Authentication
    try {
      fb.UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      ).timeout(const Duration(seconds: 15), onTimeout: () {
        throw Exception('Network request timed out during authentication.');
      });

      final String uid = userCredential.user!.uid;

      DataSnapshot userSnap = await _usersRef.child(uid).get().timeout(const Duration(seconds: 15), onTimeout: () {
        throw Exception('Network request timed out while fetching profile.');
      });

      UserModel userModel;
      if (userSnap.exists && userSnap.value != null) {
        final Map<String, dynamic> data = Map<String, dynamic>.from(userSnap.value as Map);
        userModel = UserModel.fromMap(data, uid);
      } else {
        userModel = UserModel(
          uid: uid,
          firstName: cleanEmail.split('@')[0],
          lastName: '',
          email: cleanEmail,
          phone: '',
          location: '',
          role: selectedRole != UserRole.none ? selectedRole : UserRole.customer,
          createdAt: DateTime.now(),
        );
        await _usersRef.child(uid).set(userModel.toMap()).timeout(const Duration(seconds: 15), onTimeout: () {
          throw Exception('Network request timed out while saving default profile.');
        });
      }

      return AuthResult(isSuccess: true, userModel: userModel);
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult(isSuccess: false, errorMessage: _handleFirebaseAuthError(e));
    } catch (e) {
      return AuthResult(isSuccess: false, errorMessage: _formatGenericError(e));
    }
  }

  /// Send Password Reset Email
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return AuthResult(isSuccess: true);
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult(isSuccess: false, errorMessage: _handleFirebaseAuthError(e));
    } catch (e) {
      return AuthResult(isSuccess: false, errorMessage: _formatGenericError(e));
    }
  }

  /// Sign Out current user
  Future<void> signOut() async {
    await _apiService.logout();
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  String _handleFirebaseAuthError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account with this email address already exists. Please sign in instead.';
      case 'invalid-email':
        return 'The email address is not valid. Please check and try again.';
      case 'weak-password':
        return 'The password is too weak. Please use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password. Please check your credentials.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }

  String _formatGenericError(dynamic e) {
    String msg = e.toString();
    if (msg.contains('permission-denied') || msg.contains('PERMISSION_DENIED')) {
      return 'Database Permission Denied. Please ensure your Database Security Rules allow read/write.';
    }
    return 'An unexpected error occurred: $msg';
  }
}
