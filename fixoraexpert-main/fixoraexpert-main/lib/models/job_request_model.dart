class JobRequestModel {
  final String id; // requestId
  final String customerId;
  final String title;
  final String productName;
  final String category; // serviceType
  final String iconType;
  final String location;
  final String address; // customerAddress
  final double customerLatitude;
  final double customerLongitude;
  final double? technicianLatitude;
  final double? technicianLongitude;
  final String distance;
  final double distanceKm;
  final String duration;
  final String estimatedTravelTime;
  final String scheduledDate;
  final String scheduledTime;
  final int estimateMin;
  final int estimateMax;
  final String estimatedPrice;
  final String customerName;
  final String customerPhone;
  final double customerRating;
  final String reportedIssue; // description
  final List<String> images; // customer uploaded problem photos
  final String urgency; // 'Emergency' | 'High' | 'Normal' | 'Low'
  final String
      status; // 'AVAILABLE' | 'ACCEPTED' | 'EN_ROUTE' | 'ARRIVED' | 'SERVICE_STARTED' | 'COMPLETED' | 'DECLINED'
  final String? acceptedBy; // technicianId
  final String createdAt;
  final String requestedTime;
  final Map<String, dynamic>? aiDiagnosis;

  JobRequestModel({
    required this.id,
    this.customerId = 'CUST-1001',
    required this.title,
    String? productName,
    required this.category,
    required this.iconType,
    required this.location,
    required this.address,
    this.customerLatitude = 13.0827,
    this.customerLongitude = 80.2107,
    this.technicianLatitude,
    this.technicianLongitude,
    required this.distance,
    required this.distanceKm,
    required this.duration,
    this.estimatedTravelTime = '8 min',
    required this.scheduledDate,
    required this.scheduledTime,
    required this.estimateMin,
    required this.estimateMax,
    required this.estimatedPrice,
    required this.customerName,
    required this.customerPhone,
    required this.customerRating,
    required this.reportedIssue,
    this.images = const [],
    required this.urgency,
    required this.status,
    this.acceptedBy,
    required this.createdAt,
    this.requestedTime = 'Today • 4:30 PM',
    this.aiDiagnosis,
  }) : productName = (productName != null && productName.trim().isNotEmpty)
            ? productName
            : title;

  static String _parseTimestamp(dynamic val) {
    if (val == null) {
      return DateTime.now().toIso8601String();
    }
    if (val is String) {
      return val;
    }
    if (val is num) {
      return DateTime.fromMillisecondsSinceEpoch(val.toInt()).toIso8601String();
    }
    try {
      final dynamic d = val;
      if (d.toDate != null) {
        return (d.toDate() as DateTime).toIso8601String();
      }
    } catch (_) {}
    return val.toString();
  }

  factory JobRequestModel.fromJson(Map<String, dynamic> json) {
    // Normalize status from legacy 'pending'
    String rawStatus = (json['status'] ?? 'AVAILABLE').toString();
    final lowerStatus = rawStatus.toLowerCase();
    if (lowerStatus == 'pending' ||
        lowerStatus == 'available' ||
        lowerStatus == 'requested' ||
        lowerStatus == 'matching' ||
        lowerStatus == 'assigned') {
      rawStatus = 'AVAILABLE';
    } else if (lowerStatus == 'accepted') {
      rawStatus = 'ACCEPTED';
    } else if (lowerStatus == 'completed') {
      rawStatus = 'COMPLETED';
    } else if (lowerStatus == 'declined' ||
        lowerStatus == 'cancelled' ||
        lowerStatus == 'rejected') {
      rawStatus = 'DECLINED';
    } else if (lowerStatus == 'en_route' || lowerStatus == 'on_the_way') {
      rawStatus = 'EN_ROUTE';
    } else if (lowerStatus == 'arrived') {
      rawStatus = 'ARRIVED';
    } else if (lowerStatus == 'service_started' ||
        lowerStatus == 'in_progress') {
      rawStatus = 'SERVICE_STARTED';
    }

    final rawProduct = json['productName'] ??
        json['product'] ??
        json['applianceName'] ??
        json['device'] ??
        json['appliance'];
    String pName =
        (rawProduct != null && rawProduct.toString().trim().isNotEmpty)
            ? rawProduct.toString().trim()
            : '';

    final reqId = (json['id'] ?? json['requestId'] ?? '').toString();
    final rawTitle = (json['title'] ?? '').toString();
    final lowerTitle = rawTitle.toLowerCase();

    if (pName.isEmpty || pName == rawTitle) {
      if (reqId == 'REQ-0231' ||
          lowerTitle.contains('socket') ||
          lowerTitle.contains('mcb')) {
        pName = '16A Modular Power Socket';
      } else if (reqId == 'REQ-0232' ||
          lowerTitle.contains('cooling') ||
          lowerTitle.contains('blower')) {
        pName = 'Voltas 1.5 Ton Split AC';
      } else if (reqId == 'REQ-0233' ||
          lowerTitle.contains('pipeline') ||
          lowerTitle.contains('valve')) {
        pName = 'Concealed Water Valve Pipe';
      } else if (reqId == 'REQ-0234' ||
          lowerTitle.contains('washing machine') ||
          lowerTitle.contains('drum')) {
        pName = 'IFB Front Load Washer';
      } else if (reqId == 'REQ-0235' ||
          lowerTitle.contains('inverter') ||
          lowerTitle.contains('battery')) {
        pName = 'Luminous 150Ah Tubular Battery';
      } else if (reqId == 'REQ-0236' ||
          lowerTitle.contains('indoor unit') ||
          lowerTitle.contains('leakage')) {
        pName = 'Daikin Inverter Split AC';
      } else if (reqId == 'REQ-0237' ||
          lowerTitle.contains('subpanel') ||
          lowerTitle.contains('commercial')) {
        pName = 'Schneider 3-Phase Subpanel';
      } else if (reqId == 'REQ-0238' ||
          lowerTitle.contains('tank') ||
          lowerTitle.contains('overhead')) {
        pName = 'Sintex 1000L Overhead Water Tank';
      } else if (reqId == 'REQ-SLM-01' || lowerTitle.contains('borewell')) {
        pName = 'CRI 1.5 HP Submersible Pump';
      } else if (reqId == 'REQ-SLM-02' || lowerTitle.contains('loom')) {
        pName = 'L&T 63A Industrial Subpanel';
      } else if (reqId == 'REQ-SLM-03' || lowerTitle.contains('ro plant')) {
        pName = 'Commercial 250 LPH RO System';
      } else if (rawTitle.isNotEmpty) {
        pName = rawTitle;
      } else {
        pName = 'Appliance / Equipment';
      }
    }

    final List<String> extractedImages = () {
      if (json['images'] is List) {
        final list = (json['images'] as List)
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
        if (list.isNotEmpty) return list;
      }
      if (json['photos'] is List) {
        final list = (json['photos'] as List)
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
        if (list.isNotEmpty) return list;
      }
      if (json['problemImages'] is List) {
        final list = (json['problemImages'] as List)
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
        if (list.isNotEmpty) return list;
      }
      final single = json['imageUrl'] ??
          json['problem_photo_url'] ??
          json['problemPhotoUrl'] ??
          json['problemImage'] ??
          json['productImage'] ??
          json['photoUrl'] ??
          json['problemImageUrl'] ??
          json['image'] ??
          json['attachmentUrl'] ??
          json['customerImage'];
      if (single != null && single.toString().trim().isNotEmpty) {
        return [single.toString().trim()];
      }
      return <String>[];
    }();

    final List<String> finalImages = () {
      if (extractedImages.isNotEmpty &&
          !extractedImages.every((img) => img.contains('app_logo'))) {
        return extractedImages;
      }
      final cat = (json['category'] ?? json['serviceType'] ?? '')
          .toString()
          .toLowerCase();

      if (reqId == 'REQ-0231' ||
          lowerTitle.contains('socket') ||
          lowerTitle.contains('mcb')) {
        return ['assets/images/problems/socket_spark_burn.jpg'];
      }
      if (reqId == 'REQ-0232' ||
          lowerTitle.contains('cooling') ||
          lowerTitle.contains('blower')) {
        return [
          'assets/images/problems/ac_clogged_filter.jpg',
          'assets/images/problems/ac_water_leak.jpg',
        ];
      }
      if (reqId == 'REQ-0233' ||
          lowerTitle.contains('pipeline') ||
          lowerTitle.contains('valve')) {
        return ['assets/images/problems/pipe_leak_valve.jpg'];
      }
      if (reqId == 'REQ-0234' ||
          lowerTitle.contains('washing machine') ||
          lowerTitle.contains('drum')) {
        return ['assets/images/problems/washing_machine_problem.jpg'];
      }
      if (reqId == 'REQ-0235' ||
          lowerTitle.contains('inverter') ||
          lowerTitle.contains('battery')) {
        return ['assets/images/problems/inverter_battery.jpg'];
      }
      if (reqId == 'REQ-0236' ||
          lowerTitle.contains('indoor unit') ||
          lowerTitle.contains('leakage')) {
        return ['assets/images/problems/ac_water_leak.jpg'];
      }
      if (reqId == 'REQ-0237' ||
          lowerTitle.contains('subpanel') ||
          lowerTitle.contains('commercial')) {
        return ['assets/images/problems/commercial_panel.jpg'];
      }
      if (reqId == 'REQ-0238' ||
          lowerTitle.contains('tank') ||
          lowerTitle.contains('overhead')) {
        return ['assets/images/problems/water_tank_pipe.jpg'];
      }

      if (cat.contains('elect') || cat.contains('wire')) {
        return ['assets/images/problems/socket_spark_burn.jpg'];
      }
      if (cat.contains('ac') || cat.contains('hvac') || cat.contains('cool')) {
        return ['assets/images/problems/ac_clogged_filter.jpg'];
      }
      if (cat.contains('plumb') ||
          cat.contains('pipe') ||
          cat.contains('water')) {
        return ['assets/images/problems/pipe_leak_valve.jpg'];
      }
      if (cat.contains('appliance') || cat.contains('wash')) {
        return ['assets/images/problems/washing_machine_problem.jpg'];
      }
      return <String>[];
    }();

    final bookingRef = (json['booking_reference'] ?? json['bookingReference'] ?? json['id'] ?? json['requestId'] ?? '').toString();
    final serviceTitle = (json['service_name'] ?? json['serviceName'] ?? json['title'] ?? '').toString();
    final categoryName = (json['category_name'] ?? json['category'] ?? json['serviceType'] ?? '').toString();
    final addressText = (json['pickup_address'] ?? json['pickupAddress'] ?? json['address'] ?? json['customerAddress'] ?? '').toString();
    final customerNameText = (json['customer_name'] ?? json['customerName'] ?? '').toString();
    final customerPhoneText = (json['customer_phone'] ?? json['customerPhone'] ?? '').toString();
    final issueDescription = (json['problem_description'] ?? json['problemDescription'] ?? json['reportedIssue'] ?? json['description'] ?? '').toString();
    final dKm = (json['distance_km'] as num?)?.toDouble() ?? (json['distanceKm'] as num?)?.toDouble() ?? 0.0;
    final distText = json['distance'] ?? (dKm > 0 ? '${dKm.toStringAsFixed(1)} km' : '2.4 km');

    final rawEst = json['final_price'] ?? json['estimated_price'] ?? json['estimatedPrice'];
    final num? estNum = rawEst is num ? rawEst : num.tryParse(rawEst?.toString() ?? '');
    final int estInt = estNum?.round() ?? 450;
    final estPriceStr = rawEst != null
        ? (rawEst.toString().startsWith('₹') ? rawEst.toString() : '₹$rawEst')
        : '₹450 – ₹800';

    return JobRequestModel(
      id: bookingRef.isNotEmpty ? bookingRef : reqId,
      customerId: (json['customer_id'] ?? json['customerId'] ?? 'CUST-1001').toString(),
      title: serviceTitle.isNotEmpty ? serviceTitle : (json['title'] ?? ''),
      productName: pName.isNotEmpty ? pName : (serviceTitle.isNotEmpty ? serviceTitle : 'Appliance / Equipment'),
      category: categoryName.isNotEmpty ? categoryName : 'General Services',
      iconType: json['iconType'] ?? 'flash',
      location: json['location'] ?? json['operating_city'] ?? (addressText.isNotEmpty ? addressText.split(',').first : 'Chennai'),
      address: addressText.isNotEmpty ? addressText : 'Customer Location, Chennai',
      customerLatitude: (json['customerLatitude'] as num?)?.toDouble() ??
          (json['service_latitude'] as num?)?.toDouble() ??
          (json['latitude'] as num?)?.toDouble() ??
          13.0827,
      customerLongitude: (json['customerLongitude'] as num?)?.toDouble() ??
          (json['service_longitude'] as num?)?.toDouble() ??
          (json['longitude'] as num?)?.toDouble() ??
          80.2107,
      technicianLatitude: (json['technicianLatitude'] as num?)?.toDouble(),
      technicianLongitude: (json['technicianLongitude'] as num?)?.toDouble(),
      distance: distText,
      distanceKm: dKm > 0 ? dKm : 2.4,
      duration: json['duration'] ?? '45 min',
      estimatedTravelTime: json['estimatedTravelTime'] ?? '8 min',
      scheduledDate: json['scheduledDate'] ?? 'Today',
      scheduledTime: json['scheduledTime'] ?? '4:30 PM',
      estimateMin: (json['estimateMin'] as num?)?.toInt() ?? estInt,
      estimateMax: (json['estimateMax'] as num?)?.toInt() ?? estInt,
      estimatedPrice: estPriceStr,
      customerName: customerNameText.isNotEmpty ? customerNameText : 'Customer',
      customerPhone: customerPhoneText.isNotEmpty ? customerPhoneText : '+91 98401 23456',
      customerRating: (json['customerRating'] as num?)?.toDouble() ?? 5.0,
      reportedIssue: issueDescription,
      images: finalImages,
      urgency: json['urgency'] ?? 'Normal',
      status: rawStatus,
      acceptedBy: json['acceptedBy'] ??
          json['assigned_provider_id']?.toString() ??
          json['assignedTechnicianId'] ??
          json['technicianId'],
      createdAt: _parseTimestamp(json['createdAt'] ?? json['created_at']),
      requestedTime: json['requestedTime'] ??
          '${json['scheduledDate'] ?? 'Today'} • ${json['scheduledTime'] ?? '4:30 PM'}',
      aiDiagnosis: json['aiDiagnosis'] != null
          ? Map<String, dynamic>.from(json['aiDiagnosis'])
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'requestId': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'serviceType': category,
      'problemDescription': reportedIssue,
      'imageUrl': images.isNotEmpty ? images.first : null,
      'images': images,
      'country': 'India',
      'state': 'Tamil Nadu',
      'city': location.toLowerCase().contains('salem') ? 'Salem' : 'Chennai',
      'address': address,
      'latitude': customerLatitude,
      'longitude': customerLongitude,
      'status': status == 'AVAILABLE' ? 'pending' : status.toLowerCase(),
      'assignedTechnicianId': acceptedBy,
      'assignedTechnicianName': null,
      'createdAt': createdAt,
      'title': title,
      'productName': productName,
      'estimatedPrice': estimatedPrice,
      'estimateMin': estimateMin,
      'estimateMax': estimateMax,
      'urgency': urgency,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'requestId': id,
      'customerId': customerId,
      'title': title,
      'productName': productName,
      'category': category,
      'serviceType': category,
      'iconType': iconType,
      'location': location,
      'address': address,
      'customerAddress': address,
      'customerLatitude': customerLatitude,
      'customerLongitude': customerLongitude,
      'technicianLatitude': technicianLatitude,
      'technicianLongitude': technicianLongitude,
      'distance': distance,
      'distanceKm': distanceKm,
      'duration': duration,
      'estimatedTravelTime': estimatedTravelTime,
      'scheduledDate': scheduledDate,
      'scheduledTime': scheduledTime,
      'estimateMin': estimateMin,
      'estimateMax': estimateMax,
      'estimatedPrice': estimatedPrice,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerRating': customerRating,
      'reportedIssue': reportedIssue,
      'description': reportedIssue,
      'images': images,
      'urgency': urgency,
      'status': status,
      'acceptedBy': acceptedBy,
      'technicianId': acceptedBy,
      'createdAt': createdAt,
      'requestedTime': requestedTime,
      'aiDiagnosis': aiDiagnosis,
    };
  }

  bool get isAvailable => status == 'AVAILABLE';
  bool get isAccepted => status == 'ACCEPTED';
  bool get isEnRoute => status == 'EN_ROUTE';
  bool get isArrived => status == 'ARRIVED';
  bool get isServiceStarted => status == 'SERVICE_STARTED';
  bool get isCompleted => status == 'COMPLETED';

  JobRequestModel copyWith({
    String? status,
    String? acceptedBy,
    String? productName,
    List<String>? images,
    double? technicianLatitude,
    double? technicianLongitude,
    double? distanceKm,
    String? distance,
    String? estimatedTravelTime,
  }) {
    return JobRequestModel(
      id: id,
      customerId: customerId,
      title: title,
      productName: productName ?? this.productName,
      category: category,
      iconType: iconType,
      location: location,
      address: address,
      customerLatitude: customerLatitude,
      customerLongitude: customerLongitude,
      technicianLatitude: technicianLatitude ?? this.technicianLatitude,
      technicianLongitude: technicianLongitude ?? this.technicianLongitude,
      distance: distance ?? this.distance,
      distanceKm: distanceKm ?? this.distanceKm,
      duration: duration,
      estimatedTravelTime: estimatedTravelTime ?? this.estimatedTravelTime,
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      estimateMin: estimateMin,
      estimateMax: estimateMax,
      estimatedPrice: estimatedPrice,
      customerName: customerName,
      customerPhone: customerPhone,
      customerRating: customerRating,
      reportedIssue: reportedIssue,
      images: images ?? this.images,
      urgency: urgency,
      status: status ?? this.status,
      acceptedBy: acceptedBy ?? this.acceptedBy,
      createdAt: createdAt,
      requestedTime: requestedTime,
      aiDiagnosis: aiDiagnosis,
    );
  }
}
