import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/technician_model.dart';
import '../models/job_request_model.dart';
import '../models/completed_job_model.dart';
import '../models/notification_model.dart';
import 'shop_service.dart';

/// Centralized Firebase Service for FIXORA EXPERT
/// Handles Cloud Firestore real-time sync, Authentication, and backend data operations
/// with built-in resilience and offline support.
class FixoraFirebaseService {
  static final FixoraFirebaseService _instance =
      FixoraFirebaseService._internal();
  factory FixoraFirebaseService() => _instance;
  FixoraFirebaseService._internal();

  static FirebaseFirestore? _resolvedFirestore;

  /// Returns the Cloud Firestore instance connected to project database 'default'
  static FirebaseFirestore get firestore {
    return _resolvedFirestore ??= FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: 'default',
    );
  }

  static void setFirestoreInstance(FirebaseFirestore instance) {
    _resolvedFirestore = instance;
  }

  static FirebaseAuth get auth => FirebaseAuth.instance;

  // Collection References - using existing Firestore collections:
  // 1. technicians
  // 2. job_requests
  // 3. completed_jobs
  static const String colTechnicians = 'technicians';
  static const String colJobRequests = 'job_requests';
  static const String colCompletedJobs = 'completed_jobs';
  static const String colNotifications = 'notifications';

  static CollectionReference<Map<String, dynamic>> get _techniciansRef =>
      firestore.collection(colTechnicians);

  static CollectionReference<Map<String, dynamic>> get _jobRequestsRef =>
      firestore.collection(colJobRequests);

  static CollectionReference<Map<String, dynamic>> get _completedJobsRef =>
      firestore.collection(colCompletedJobs);

  static CollectionReference<Map<String, dynamic>> get _notificationsRef =>
      firestore.collection(colNotifications);

  static bool _initialized = false;

  /// Initializes Firestore settings for database 'default' and verifies connection
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      final app = Firebase.app();
      _resolvedFirestore =
          FirebaseFirestore.instanceFor(app: app, databaseId: 'default');

      try {
        _resolvedFirestore!.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (_) {}

      _initialized = true;
      debugPrint(
          '[FirebaseService] Firestore persistence enabled on database: ${_resolvedFirestore!.databaseId}');
    } catch (e) {
      debugPrint('[FirebaseService] Settings init warning: $e');
    }
  }

  // =========================================================================
  // TECHNICIAN BACKEND OPERATIONS
  // =========================================================================

  /// Save or update technician profile in Firestore
  static Future<bool> saveTechnician(TechnicianModel tech) async {
    try {
      await _techniciansRef
          .doc(tech.id)
          .set(tech.toJson(), SetOptions(merge: true));
      debugPrint('[FirebaseService] Technician saved to Firestore: ${tech.id}');
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error saving technician: $e');
      return false;
    }
  }

  /// Get technician by document ID
  static Future<TechnicianModel?> getTechnician(String id) async {
    try {
      final doc = await _techniciansRef.doc(id).get();
      if (doc.exists && doc.data() != null) {
        return TechnicianModel.fromJson(doc.data()!);
      }
    } catch (e) {
      debugPrint('[FirebaseService] Error getting technician $id: $e');
    }
    return null;
  }

  /// Search technician by mobile, email or displayId
  static Future<TechnicianModel?> findTechnicianByIdentifier(
      String identifier) async {
    final clean = identifier.trim().toLowerCase();
    try {
      // Check mobile
      var snap = await _techniciansRef
          .where('mobileNumber', isEqualTo: identifier.trim())
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        return TechnicianModel.fromJson(snap.docs.first.data());
      }
      // Check displayId (e.g. FXR-0234)
      snap = await _techniciansRef
          .where('displayId', isEqualTo: identifier.trim().toUpperCase())
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        return TechnicianModel.fromJson(snap.docs.first.data());
      }
      // Check email
      snap =
          await _techniciansRef.where('email', isEqualTo: clean).limit(1).get();
      if (snap.docs.isNotEmpty) {
        return TechnicianModel.fromJson(snap.docs.first.data());
      }
    } catch (e) {
      debugPrint('[FirebaseService] Error querying technician: $e');
    }
    return null;
  }

  /// Update availability status in Firestore (AVAILABLE, BUSY, OFFLINE)
  static Future<bool> updateTechnicianAvailability(
      String techId, String status) async {
    try {
      await _techniciansRef.doc(techId).update({
        'availabilityStatus': status,
        'updatedAt': DateTime.now().toIso8601String(),
      });
      debugPrint(
          '[FirebaseService] Technician $techId status updated to $status');
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error updating availability: $e');
      return false;
    }
  }

  /// Update technician GPS coordinates and service area
  static Future<bool> updateTechnicianLocation({
    required String techId,
    required double latitude,
    required double longitude,
    required String locality,
    required int radiusKm,
  }) async {
    try {
      await _techniciansRef.doc(techId).update({
        'latitude': latitude,
        'longitude': longitude,
        'serviceRadiusKm': radiusKm,
        'serviceArea.locality': locality,
        'serviceArea.latitude': latitude,
        'serviceArea.longitude': longitude,
        'serviceArea.radiusKm': radiusKm,
        'updatedAt': DateTime.now().toIso8601String(),
      });
      debugPrint(
          '[FirebaseService] Technician $techId location updated: ($latitude, $longitude)');
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error updating location: $e');
      return false;
    }
  }

  // =========================================================================
  // SERVICE REQUESTS BACKEND OPERATIONS (Cloud Firestore 'service_requests')
  // =========================================================================

  /// Real-time stream of all pending service requests for technicians
  /// Uses snapshots() to update automatically when a new request is created
  static Stream<List<JobRequestModel>> streamPendingRequests() {
    return _jobRequestsRef.snapshots().map((snap) {
      final list = snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        data['requestId'] = doc.id;
        return JobRequestModel.fromJson(data);
      }).where((r) {
        final s = r.status.toLowerCase();
        return s == 'pending' || s == 'available';
      }).toList();

      // Sort newest first using createdAt
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Real-time stream of all job requests from Firestore
  static Stream<List<JobRequestModel>> streamJobRequests() {
    return _jobRequestsRef.snapshots().map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        data['requestId'] = doc.id;
        return JobRequestModel.fromJson(data);
      }).toList();
    });
  }

  /// Fetch all job requests once from Firestore (supporting both service_requests and job_requests)
  static Future<List<JobRequestModel>> getJobRequests() async {
    try {
      final snap = await _jobRequestsRef.get();
      final Map<String, JobRequestModel> results = {};
      for (final doc in snap.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        data['requestId'] = doc.id;
        results[doc.id] = JobRequestModel.fromJson(data);
      }

      // Also query fallback 'job_requests' if legacy entries exist
      try {
        final legacySnap = await firestore.collection('job_requests').get();
        for (final doc in legacySnap.docs) {
          if (!results.containsKey(doc.id)) {
            final data = doc.data();
            data['id'] = doc.id;
            results[doc.id] = JobRequestModel.fromJson(data);
          }
        }
      } catch (_) {}

      if (results.isNotEmpty) {
        return results.values.toList();
      }
    } catch (e) {
      debugPrint('[FirebaseService] Error fetching job requests: $e');
    }
    return [];
  }

  /// Create and save a new customer service request directly to Firestore
  static Future<bool> createServiceRequest(JobRequestModel req) async {
    try {
      final docRef = req.id.isNotEmpty
          ? _jobRequestsRef.doc(req.id)
          : _jobRequestsRef.doc();

      final Map<String, dynamic> firestoreData = req.toFirestore();
      firestoreData['requestId'] = docRef.id;
      firestoreData['id'] = docRef.id;
      firestoreData['createdAt'] = FieldValue.serverTimestamp();
      firestoreData['status'] = 'pending';

      await docRef.set(firestoreData, SetOptions(merge: true));
      debugPrint(
          '[FirebaseService] Service request ${docRef.id} created successfully in Firestore.');
      return true;
    } catch (e) {
      debugPrint(
          '[FirebaseService] Error creating service request in Firestore: $e');
      return false;
    }
  }

  /// Save or update a service request in Firestore
  static Future<bool> saveJobRequest(JobRequestModel req) async {
    try {
      final Map<String, dynamic> data = req.toFirestore();
      await _jobRequestsRef.doc(req.id).set(data, SetOptions(merge: true));
      debugPrint('[FirebaseService] Job request ${req.id} saved to Firestore.');
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error saving job request: $e');
      return false;
    }
  }

  /// Real-time stream of a single specific job request
  static Stream<JobRequestModel?> streamSingleJobRequest(String requestId) {
    return _jobRequestsRef.doc(requestId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      final data = doc.data()!;
      data['id'] = doc.id;
      data['requestId'] = doc.id;
      return JobRequestModel.fromJson(data);
    });
  }

  /// ATOMIC ACCEPT REQUEST:
  /// Verifies that the request status is still 'pending' / 'available' before updating.
  /// Prevents multiple technicians from accepting the same request simultaneously.
  static Future<Map<String, dynamic>> acceptJobRequestAtomic({
    required String requestId,
    required String technicianId,
    required String technicianName,
  }) async {
    try {
      final docRef = _jobRequestsRef.doc(requestId);
      return await firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists || snapshot.data() == null) {
          return {
            'success': false,
            'message': 'Service request not found.',
          };
        }

        final data = snapshot.data()!;
        final currentStatus = (data['status'] ?? '').toString().toLowerCase();

        // Check if another technician has already accepted
        if (currentStatus != 'pending' && currentStatus != 'available') {
          return {
            'success': false,
            'alreadyAccepted': true,
            'message': 'Another technician has already accepted this request.',
          };
        }

        // Atomically update document in job_requests
        transaction.update(docRef, {
          'status': 'accepted',
          'technicianId': technicianId,
          'technicianName': technicianName,
          'assignedTechnicianId': technicianId,
          'assignedTechnicianName': technicianName,
          'acceptedBy': technicianId,
          'acceptedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return {
          'success': true,
          'message': 'Request accepted successfully!',
        };
      });
    } catch (e) {
      debugPrint('[FirebaseService] Atomic accept error: $e');
      return {
        'success': false,
        'message': 'Network/Firestore error accepting request: $e',
      };
    }
  }

  /// Decline request: updates status to 'declined' without deleting Firestore document
  static Future<bool> declineJobRequest({
    required String requestId,
    required String technicianId,
    String? reason,
  }) async {
    try {
      await _jobRequestsRef.doc(requestId).update({
        'status': 'declined',
        'declinedBy': technicianId,
        'declineReason': reason ?? 'Technician declined',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      debugPrint(
          '[FirebaseService] Request $requestId marked as declined in Firestore.');
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error declining request: $e');
      return false;
    }
  }

  /// Mark accepted job as completed in Firestore
  static Future<bool> completeJobRequest({
    required String requestId,
    required String technicianId,
    int? amountEarned,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (amountEarned != null && amountEarned > 0) {
        updates['amountEarned'] = amountEarned;
      }
      await _jobRequestsRef.doc(requestId).update(updates);
      debugPrint(
          '[FirebaseService] Request $requestId marked as completed in Firestore.');
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error completing job in Firestore: $e');
      return false;
    }
  }

  /// Update job status and technician dispatch tracking in Firestore
  static Future<bool> updateJobStatus({
    required String requestId,
    required String newStatus,
    String? technicianId,
    double? technicianLatitude,
    double? technicianLongitude,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'status': newStatus.toLowerCase(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (technicianId != null) {
        updates['assignedTechnicianId'] = technicianId;
        updates['acceptedBy'] = technicianId;
      }
      if (technicianLatitude != null) {
        updates['technicianLatitude'] = technicianLatitude;
      }
      if (technicianLongitude != null) {
        updates['technicianLongitude'] = technicianLongitude;
      }
      if (newStatus.toUpperCase() == 'ACCEPTED') {
        updates['acceptedAt'] = FieldValue.serverTimestamp();
      } else if (newStatus.toUpperCase() == 'COMPLETED') {
        updates['completedAt'] = FieldValue.serverTimestamp();
      }

      await _jobRequestsRef.doc(requestId).update(updates);
      debugPrint(
          '[FirebaseService] Job $requestId status updated to $newStatus in Firestore.');
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error updating job status: $e');
      return false;
    }
  }

  // =========================================================================
  // COMPLETED JOBS & NOTIFICATIONS
  // =========================================================================

  /// Save completed job in Firestore
  static Future<bool> saveCompletedJob(CompletedJobModel job) async {
    try {
      await _completedJobsRef
          .doc(job.id)
          .set(job.toJson(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error saving completed job: $e');
      return false;
    }
  }

  /// Fetch completed jobs from Firestore
  static Future<List<CompletedJobModel>> getCompletedJobs() async {
    try {
      final snap = await _completedJobsRef
          .orderBy('completedAt', descending: true)
          .get();
      if (snap.docs.isNotEmpty) {
        return snap.docs
            .map((doc) => CompletedJobModel.fromJson(doc.data()))
            .toList();
      }
    } catch (e) {
      debugPrint('[FirebaseService] Error fetching completed jobs: $e');
    }
    return [];
  }

  /// Save notification in Firestore
  static Future<bool> saveNotification(NotificationModel notif) async {
    try {
      await _notificationsRef
          .doc(notif.id)
          .set(notif.toJson(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('[FirebaseService] Error saving notification: $e');
      return false;
    }
  }

  /// Fetch notifications from Firestore
  static Future<List<NotificationModel>> getNotifications() async {
    try {
      final snap = await _notificationsRef.get();
      if (snap.docs.isNotEmpty) {
        return snap.docs
            .map((doc) => NotificationModel.fromJson(doc.data()))
            .toList();
      }
    } catch (e) {
      debugPrint('[FirebaseService] Error fetching notifications: $e');
    }
    return [];
  }

  // =========================================================================
  // SEED INITIAL DATA TO FIRESTORE
  // =========================================================================

  /// Seeds default requests and technician if Firestore collections are empty
  static Future<void> seedInitialDataIfEmpty({
    required List<TechnicianModel> initialTechnicians,
    required List<JobRequestModel> initialRequests,
    required List<CompletedJobModel> initialCompletedJobs,
  }) async {
    try {
      // Check technicians
      final techSnap = await _techniciansRef.limit(1).get();
      if (techSnap.docs.isEmpty) {
        debugPrint(
            '[FirebaseService] Seeding initial technicians to Firestore...');
        final batch = firestore.batch();
        for (final tech in initialTechnicians) {
          batch.set(_techniciansRef.doc(tech.id), tech.toJson());
        }
        await batch.commit();
        debugPrint('[FirebaseService] Seeded technicians successfully.');
      }

      // Check job requests
      final reqSnap = await _jobRequestsRef.limit(1).get();
      if (reqSnap.docs.isEmpty) {
        debugPrint(
            '[FirebaseService] Seeding initial job requests to Firestore...');
        final batch = firestore.batch();
        for (final req in initialRequests) {
          batch.set(_jobRequestsRef.doc(req.id), req.toJson());
        }
        await batch.commit();
        debugPrint('[FirebaseService] Seeded job requests successfully.');
      }

      // Check completed jobs
      final compSnap = await _completedJobsRef.limit(1).get();
      if (compSnap.docs.isEmpty) {
        final batch = firestore.batch();
        for (final job in initialCompletedJobs) {
          batch.set(_completedJobsRef.doc(job.id), job.toJson());
        }
        await batch.commit();
      }

      // Check products
      final prodSnap = await firestore.collection('products').limit(1).get();
      if (prodSnap.docs.isEmpty) {
        final batch = firestore.batch();
        for (final prod in ShopService.initialProducts) {
          batch.set(
              firestore.collection('products').doc(prod.id), prod.toMap());
        }
        await batch.commit();
      }

      // Check shopkeepers
      final shopSnap = await firestore.collection('shopkeepers').limit(1).get();
      if (shopSnap.docs.isEmpty) {
        final batch = firestore.batch();
        for (final shop in ShopService.initialShopkeepers) {
          batch.set(
              firestore.collection('shopkeepers').doc(shop.id), shop.toMap());
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('[FirebaseService] Note during initial seed: $e');
    }
  }
}
