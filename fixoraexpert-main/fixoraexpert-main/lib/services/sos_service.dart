import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sos_model.dart';
import '../models/job_request_model.dart';
import 'technician_service.dart';
import 'firebase_service.dart';

class EmergencyHelpline {
  final String title;
  final String number;
  final String description;
  final IconData icon;
  final Color color;

  const EmergencyHelpline({
    required this.title,
    required this.number,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class FirstAidGuide {
  final String title;
  final IconData icon;
  final Color color;
  final List<String> steps;

  const FirstAidGuide({
    required this.title,
    required this.icon,
    required this.color,
    required this.steps,
  });
}

class SosService {
  static const String colEmergencyAlerts = 'emergency_alerts';
  static const String _activeAlertKey = '@fixora_active_sos_alert';

  static final ValueNotifier<EmergencyAlertModel?> activeAlertNotifier =
      ValueNotifier<EmergencyAlertModel?>(null);

  static final List<EmergencyHelpline> helplines = [
    const EmergencyHelpline(
      title: 'National Emergency',
      number: '112',
      description: 'Unified Emergency Services (Police, Fire, Medical)',
      icon: Icons.shield_rounded,
      color: Color(0xFFEF4444),
    ),
    const EmergencyHelpline(
      title: 'Ambulance & Trauma',
      number: '108',
      description: 'Emergency Medical & Paramedic Dispatch',
      icon: Icons.medical_services_rounded,
      color: Color(0xFF10B981),
    ),
    const EmergencyHelpline(
      title: 'Police Control Room',
      number: '100',
      description: 'Law Enforcement & Immediate Protection',
      icon: Icons.local_police_rounded,
      color: Color(0xFF3B82F6),
    ),
    const EmergencyHelpline(
      title: 'FIXORA Rapid Response',
      number: '1800-419-FIXO',
      description: '24/7 Technician Safety & On-site Escort Desk',
      icon: Icons.support_agent_rounded,
      color: Color(0xFFC77A3B),
    ),
  ];

  static final List<FirstAidGuide> firstAidGuides = [
    const FirstAidGuide(
      title: 'Electrical Shock & Electrocution',
      icon: Icons.bolt_rounded,
      color: Color(0xFFF59E0B),
      steps: [
        'DO NOT touch the person with bare hands while they are touching the current source.',
        'Immediately switch off the main circuit breaker / isolator.',
        'If breaker cannot be reached, use dry non-conductive object (dry wood/plastic) to separate person.',
        'Check breathing and pulse immediately; call 108 for ambulance dispatch.',
        'If not breathing, begin CPR chest compressions immediately.',
      ],
    ),
    const FirstAidGuide(
      title: 'Road / Vehicle Accident En-Route',
      icon: Icons.motorcycle_rounded,
      color: Color(0xFFEF4444),
      steps: [
        'Move to a safe roadside spot if conscious to avoid oncoming traffic.',
        'If severe neck/spine trauma is suspected, keep the helmet ON and head stationary.',
        'Apply direct firm pressure with clean cloth or bandage to stop arterial bleeding.',
        'Share live GPS beacon via FIXORA SOS to alert the nearest response team.',
      ],
    ),
    const FirstAidGuide(
      title: 'Gas Leak / Refrigerant Inhalation',
      icon: Icons.warning_amber_rounded,
      color: Color(0xFF8B5CF6),
      steps: [
        'Evacuate immediately into open, well-ventilated outdoor air.',
        'DO NOT turn on/off any electrical switches, flashlights, or ignite matches.',
        'Cover nose and mouth with a damp cloth or face mask.',
        'If dizziness or nausea occurs, loosen tight clothing and inhale fresh air.',
      ],
    ),
    const FirstAidGuide(
      title: 'Customer Aggression & Hostility',
      icon: Icons.security_rounded,
      color: Color(0xFFEC4899),
      steps: [
        'Do not argue or escalate; step back towards an open exit or your vehicle.',
        'Trigger the silent FIXORA SOS beacon with one tap to log live coordinates.',
        'Dial Police (100) or 112 immediately if physically threatened.',
        'Leave the premises safely; safety takes priority over any tool or job.',
      ],
    ),
  ];

  /// Initialize and load any pending active emergency alert from storage
  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_activeAlertKey);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        activeAlertNotifier.value =
            EmergencyAlertModel.fromMap(map, map['id'] ?? 'SOS-ACTIVE');
      }
    } catch (e) {
      debugPrint('[SosService] Failed to load cached alert: $e');
    }
  }

  /// Broadcasts an Emergency SOS alert to Firestore, local state, and central safety hub
  static Future<EmergencyAlertModel> triggerEmergencyAlert({
    required String emergencyType,
    String? notes,
    JobRequestModel? activeJob,
  }) async {
    final tech = await TechnicianService.getCurrentSession();
    final alertId = 'SOS-${DateTime.now().millisecondsSinceEpoch}';

    final alert = EmergencyAlertModel(
      id: alertId,
      technicianId: tech?.id ?? 'TECH-UNKNOWN',
      technicianName: tech?.fullName ?? 'Technician',
      technicianPhone: tech?.mobileNumber ?? '',
      technicianTrade:
          (tech != null && tech.specializations.isNotEmpty)
              ? tech.specializations.first
              : 'Technician',
      emergencyType: emergencyType,
      latitude: (tech?.serviceArea['latitude'] as num?)?.toDouble() ?? 13.0827,
      longitude:
          (tech?.serviceArea['longitude'] as num?)?.toDouble() ?? 80.2707,
      locality:
          tech?.serviceArea['locality'] as String? ?? 'Anna Nagar, Chennai',
      activeJobId: activeJob?.id,
      notes: notes,
      timestamp: DateTime.now(),
      status: 'ACTIVE',
    );

    activeAlertNotifier.value = alert;

    // Cache to SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeAlertKey, jsonEncode(alert.toMap()));
    } catch (e) {
      debugPrint('[SosService] Cache alert error: $e');
    }

    // Attempt to broadcast to Cloud Firestore
    try {
      await FixoraFirebaseService.firestore
          .collection(colEmergencyAlerts)
          .doc(alertId)
          .set(alert.toMap());
      debugPrint('[SosService] Broadcasted SOS to Firestore: $alertId');
    } catch (e) {
      debugPrint(
          '[SosService] Firestore push error (operating with offline/local alert): $e');
    }

    return alert;
  }

  /// Resolves the active emergency alert
  static Future<void> resolveActiveAlert({String? resolutionNotes}) async {
    final current = activeAlertNotifier.value;
    if (current == null) return;

    final resolved = current.copyWith(
      status: 'RESOLVED',
      notes: resolutionNotes ?? 'Marked safe by technician',
    );

    activeAlertNotifier.value = null;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeAlertKey);
    } catch (e) {
      debugPrint('[SosService] Clear alert cache error: $e');
    }

    try {
      await FixoraFirebaseService.firestore
          .collection(colEmergencyAlerts)
          .doc(resolved.id)
          .update({
        'status': 'RESOLVED',
        'resolvedAt': DateTime.now().toIso8601String(),
        'resolutionNotes': resolutionNotes ?? 'Marked safe by technician',
      });
      debugPrint('[SosService] Resolved alert in Firestore: ${resolved.id}');
    } catch (e) {
      debugPrint('[SosService] Firestore resolve update note: $e');
    }
  }
}
