class EmergencyAlertModel {
  final String id;
  final String technicianId;
  final String technicianName;
  final String technicianPhone;
  final String technicianTrade;
  final String emergencyType;
  final double latitude;
  final double longitude;
  final String locality;
  final String? activeJobId;
  final String? notes;
  final DateTime timestamp;
  final String status; // 'ACTIVE', 'DISPATCHED', 'RESOLVED'

  const EmergencyAlertModel({
    required this.id,
    required this.technicianId,
    required this.technicianName,
    required this.technicianPhone,
    required this.technicianTrade,
    required this.emergencyType,
    required this.latitude,
    required this.longitude,
    required this.locality,
    this.activeJobId,
    this.notes,
    required this.timestamp,
    this.status = 'ACTIVE',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'technicianPhone': technicianPhone,
      'technicianTrade': technicianTrade,
      'emergencyType': emergencyType,
      'latitude': latitude,
      'longitude': longitude,
      'locality': locality,
      'activeJobId': activeJobId,
      'notes': notes,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
    };
  }

  factory EmergencyAlertModel.fromMap(Map<String, dynamic> map, String id) {
    return EmergencyAlertModel(
      id: id,
      technicianId: map['technicianId'] ?? '',
      technicianName: map['technicianName'] ?? 'Technician',
      technicianPhone: map['technicianPhone'] ?? '',
      technicianTrade: map['technicianTrade'] ?? 'Technician',
      emergencyType: map['emergencyType'] ?? 'GENERAL_SOS',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 13.0827,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 80.2707,
      locality: map['locality'] ?? 'Current Location',
      activeJobId: map['activeJobId'],
      notes: map['notes'],
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp']) ?? DateTime.now()
          : DateTime.now(),
      status: map['status'] ?? 'ACTIVE',
    );
  }

  EmergencyAlertModel copyWith({
    String? id,
    String? technicianId,
    String? technicianName,
    String? technicianPhone,
    String? technicianTrade,
    String? emergencyType,
    double? latitude,
    double? longitude,
    String? locality,
    String? activeJobId,
    String? notes,
    DateTime? timestamp,
    String? status,
  }) {
    return EmergencyAlertModel(
      id: id ?? this.id,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      technicianPhone: technicianPhone ?? this.technicianPhone,
      technicianTrade: technicianTrade ?? this.technicianTrade,
      emergencyType: emergencyType ?? this.emergencyType,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locality: locality ?? this.locality,
      activeJobId: activeJobId ?? this.activeJobId,
      notes: notes ?? this.notes,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
    );
  }
}
