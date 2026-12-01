class TechnicianModel {
  final String id;
  final String displayId;
  final String fullName;
  final String mobileNumber;
  final String email;
  final String passwordHash;
  final List<String> specializations;
  final String experience;
  final Map<String, dynamic> serviceArea;
  final Map<String, dynamic> documents;
  final bool mobileOtpVerified;
  final String verificationStatus; // 'pending' | 'approved' | 'rejected'
  final String? rejectionReason;
  final String availabilityStatus; // 'AVAILABLE' | 'OFFLINE' | 'BUSY'
  final double latitude;
  final double longitude;
  final int serviceRadiusKm;
  final String? profileImageUrl;
  final String createdAt;
  final String updatedAt;

  TechnicianModel({
    required this.id,
    required this.displayId,
    required this.fullName,
    required this.mobileNumber,
    required this.email,
    required this.passwordHash,
    required this.specializations,
    required this.experience,
    required this.serviceArea,
    required this.documents,
    required this.mobileOtpVerified,
    required this.verificationStatus,
    this.rejectionReason,
    this.availabilityStatus = 'AVAILABLE',
    this.latitude = 13.0827,
    this.longitude = 80.2107, // Anna Nagar / Sector 48 Chennai coords
    this.serviceRadiusKm = 10,
    this.profileImageUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TechnicianModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> area = {};
    if (json['serviceArea'] is Map) {
      area = Map<String, dynamic>.from(json['serviceArea']);
    } else {
      area = {
        'locality': json['address'] ?? json['locality'] ?? '',
        'city': json['city'] ?? '',
        'state': json['state'] ?? '',
        'country': json['country'] ?? 'India',
        'radiusKm': json['serviceRadiusKm'] ?? 10,
        'latitude': (json['latitude'] as num?)?.toDouble() ?? 13.0827,
        'longitude': (json['longitude'] as num?)?.toDouble() ?? 80.2107,
      };
    }
    final rawName = json['fullName'] ??
        (json['firstName'] != null
            ? '${json['firstName']} ${json['lastName'] ?? ''}'.trim()
            : '');
    final rawPhone = json['mobileNumber'] ?? json['phone'] ?? '';
    final rawSpecs = json['specializations'] ?? json['serviceType'] ?? [];

    String? photoUrl = json['profileImageUrl']?.toString() ??
        json['profileImagePath']?.toString();
    if (photoUrl == null && json['documents'] is Map) {
      final docPhoto = json['documents']['profilePhoto'];
      if (docPhoto is Map) {
        photoUrl = docPhoto['path']?.toString() ?? docPhoto['url']?.toString();
      }
    }

    return TechnicianModel(
      id: json['id'] ?? json['technicianId'] ?? '',
      displayId: json['displayId'] ?? '',
      fullName: rawName,
      mobileNumber: rawPhone,
      email: json['email'] ?? '',
      passwordHash: json['passwordHash'] ?? '',
      specializations: rawSpecs is List
          ? List<String>.from(rawSpecs)
          : [rawSpecs.toString()],
      experience: json['experience'] ?? '',
      serviceArea: area,
      documents: Map<String, dynamic>.from(json['documents'] ?? {}),
      mobileOtpVerified: json['mobileOtpVerified'] ?? false,
      verificationStatus: json['verificationStatus'] ?? 'pending',
      rejectionReason: json['rejectionReason'],
      availabilityStatus: json['availabilityStatus'] ?? 'AVAILABLE',
      latitude: (json['latitude'] as num?)?.toDouble() ??
          (area['latitude'] as num?)?.toDouble() ??
          13.0827,
      longitude: (json['longitude'] as num?)?.toDouble() ??
          (area['longitude'] as num?)?.toDouble() ??
          80.2107,
      serviceRadiusKm:
          json['serviceRadiusKm'] ?? (area['radiusKm'] as int?) ?? 10,
      profileImageUrl: photoUrl,
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    final nameParts = fullName.split(' ');
    final fName = nameParts.first;
    final lName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    return {
      'technicianId': id,
      'firstName': fName,
      'lastName': lName,
      'fullName': fullName,
      'phone': mobileNumber,
      'email': email,
      'serviceType': specializations,
      'experience': experience,
      'country': country,
      'state': state,
      'city': city,
      'address': serviceAddress,
      'latitude': latitude,
      'longitude': longitude,
      'profileImageUrl': profileImageUrl,
      'profileImagePath': profileImageUrl,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'availabilityStatus': availabilityStatus,
      'verificationStatus': verificationStatus,
      'serviceRadiusKm': serviceRadiusKm,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'displayId': displayId,
      'fullName': fullName,
      'mobileNumber': mobileNumber,
      'email': email,
      'passwordHash': passwordHash,
      'specializations': specializations,
      'experience': experience,
      'serviceArea': serviceArea,
      'documents': documents,
      'mobileOtpVerified': mobileOtpVerified,
      'verificationStatus': verificationStatus,
      'rejectionReason': rejectionReason,
      'availabilityStatus': availabilityStatus,
      'latitude': latitude,
      'longitude': longitude,
      'serviceRadiusKm': serviceRadiusKm,
      'profileImageUrl': profileImageUrl,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  String get serviceAreaLocality {
    final loc = serviceArea['locality'] ??
        serviceArea['serviceAddress'] ??
        serviceArea['address'];
    if (loc != null && loc.toString().trim().isNotEmpty) {
      return loc.toString().trim();
    }
    return '';
  }

  String get country => serviceArea['country'] ?? 'India';
  String get state => serviceArea['state'] ?? 'Tamil Nadu';
  String get city => serviceArea['city'] ?? 'Chennai';
  String get serviceAddress =>
      serviceArea['serviceAddress'] ?? serviceArea['locality'] ?? '';
  String get pincode => serviceArea['pincode'] ?? '';
  bool get isApproved => verificationStatus == 'approved';
  bool get isAvailable => availabilityStatus == 'AVAILABLE';
  bool get isBusy => availabilityStatus == 'BUSY';
  bool get isOffline => availabilityStatus == 'OFFLINE';

  TechnicianModel copyWith({
    String? id,
    String? fullName,
    String? mobileNumber,
    String? email,
    List<String>? specializations,
    String? experience,
    Map<String, dynamic>? serviceArea,
    Map<String, dynamic>? documents,
    bool? mobileOtpVerified,
    String? verificationStatus,
    String? rejectionReason,
    String? availabilityStatus,
    double? latitude,
    double? longitude,
    int? serviceRadiusKm,
    String? profileImageUrl,
    String? updatedAt,
  }) {
    return TechnicianModel(
      id: id ?? this.id,
      displayId: displayId,
      fullName: fullName ?? this.fullName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      passwordHash: passwordHash,
      specializations: specializations ?? this.specializations,
      experience: experience ?? this.experience,
      serviceArea: serviceArea ?? this.serviceArea,
      documents: documents ?? this.documents,
      mobileOtpVerified: mobileOtpVerified ?? this.mobileOtpVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      serviceRadiusKm: serviceRadiusKm ?? this.serviceRadiusKm,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
