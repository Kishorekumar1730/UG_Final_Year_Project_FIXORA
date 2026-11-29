import 'dart:convert';
import 'package:crypto/crypto.dart';

class CryptoUtil {
  static const String salt = 'fixora_expert_salt_2026_sec';
  static const String _secretKey =
      'fixora_expert_master_secret_key_2026_secure_hmac';

  /// Hashes passwords securely using SHA-256 and salt
  static String hashPassword(String password) {
    final bytes = utf8.encode('$password$salt');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Generates a signed tamper-proof session token with expiration
  static String generateAuthToken({
    required String userId,
    required String role,
    required DateTime expiresAt,
  }) {
    final iat = DateTime.now().millisecondsSinceEpoch;
    final exp = expiresAt.millisecondsSinceEpoch;
    final payloadString = '$userId|$role|$iat|$exp';
    final hmac = Hmac(sha256, utf8.encode(_secretKey));
    final signature = hmac.convert(utf8.encode(payloadString)).toString();
    return '$payloadString|$signature';
  }

  /// Verifies a signed session token: checks cryptographic HMAC signature and expiry
  static Map<String, dynamic>? verifyAuthToken(String token) {
    try {
      final parts = token.trim().split('|');
      if (parts.length != 5) return null;

      final userId = parts[0];
      final role = parts[1];
      final iat = int.tryParse(parts[2]);
      final exp = int.tryParse(parts[3]);
      final providedSignature = parts[4];

      if (iat == null || exp == null) return null;

      // Recompute expected HMAC-SHA256 signature
      final payloadString = '$userId|$role|$iat|$exp';
      final hmac = Hmac(sha256, utf8.encode(_secretKey));
      final expectedSignature =
          hmac.convert(utf8.encode(payloadString)).toString();

      // Signature integrity check
      if (providedSignature != expectedSignature) {
        return null; // Tampered token
      }

      // Check token expiration
      final nowMillis = DateTime.now().millisecondsSinceEpoch;
      if (nowMillis > exp) {
        return null; // Expired token
      }

      return {
        'sub': userId,
        'role': role,
        'iat': iat,
        'exp': exp,
      };
    } catch (_) {
      return null;
    }
  }
}
