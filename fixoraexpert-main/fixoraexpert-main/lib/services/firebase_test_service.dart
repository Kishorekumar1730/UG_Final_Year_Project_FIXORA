import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'firebase_service.dart';

/// Clean, production-safe test service to verify Firebase Firestore connectivity.
/// Easily removable once connectivity testing is completed.
class FirebaseTestService {
  /// Writes a test document to 'test' collection, reads it back, and verifies the round-trip.
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      final firestore = FixoraFirebaseService.firestore;
      final testCollection = firestore.collection('test');

      // 1. Write document with auto-generated ID
      final docRef = testCollection.doc();
      final testPayload = <String, dynamic>{
        'status': 'connected',
        'app': 'fixora_expert',
        'timestamp': FieldValue.serverTimestamp(),
      };

      // Write to Cloud Firestore with 10s timeout
      await docRef.set(testPayload).timeout(
            const Duration(seconds: 10),
            onTimeout: () =>
                throw 'Connection timed out while writing to Cloud Firestore.',
          );

      // 2. Read the same test document back from server
      final docSnapshot =
          await docRef.get(const GetOptions(source: Source.server)).timeout(
                const Duration(seconds: 10),
                onTimeout: () =>
                    throw 'Connection timed out while reading from Cloud Firestore.',
              );

      // 3. Verify write and read succeeded
      if (docSnapshot.exists && docSnapshot.data() != null) {
        final data = docSnapshot.data()!;
        final status = data['status'];
        final app = data['app'];

        if (status == 'connected' && app == 'fixora_expert') {
          return {
            'success': true,
            'message': 'Firebase connected successfully',
            'docId': docRef.id,
            'databaseId': firestore.databaseId,
            'data': data,
          };
        }
      }

      return {
        'success': false,
        'message': 'Document written but verification failed on read-back.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Firebase connection failed: $e',
      };
    }
  }

  /// Triggers the connection test and displays immediate UI feedback via SnackBar.
  static Future<void> runTestWithUiFeedback(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    // Show initial loading notice
    scaffoldMessenger.hideCurrentSnackBar();
    scaffoldMessenger.showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text('Testing Firebase connection...'),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    final result = await testConnection();

    scaffoldMessenger.hideCurrentSnackBar();
    if (result['success'] == true) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1B5E20),
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline,
                  color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result['message'] as String,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFB71C1C),
          content: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result['message'] as String,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }
}
