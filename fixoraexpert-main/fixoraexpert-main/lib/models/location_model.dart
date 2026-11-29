import 'dart:math' as math;

class LocationModel {
  final double latitude;
  final double longitude;
  final String address;
  final String locality;

  const LocationModel({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.locality,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 13.0827,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 80.2707,
      address: json['address'] ?? 'Anna Nagar, Chennai',
      locality: json['locality'] ?? 'Sector 48',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'locality': locality,
    };
  }

  LocationModel copyWith({
    double? latitude,
    double? longitude,
    String? address,
    String? locality,
  }) {
    return LocationModel(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      locality: locality ?? this.locality,
    );
  }
}

class LocationUtil {
  /// Haversine formula to calculate the great-circle distance between two points in kilometers.
  static double calculateDistanceKm({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    const double earthRadiusKm = 6371.0;
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    final distance = earthRadiusKm * c;
    return double.parse(distance.toStringAsFixed(1));
  }

  static double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180.0);
  }

  /// Calculates estimated travel time formatted as string e.g., "8 min" or "1 hr 15 min"
  /// assuming an average urban dispatch speed of 25 km/h.
  static String calculateEstimatedTravelTime(double distanceKm) {
    if (distanceKm <= 0.1) return '1 min';
    // Urban speed ~ 25 km/h
    final totalMinutes = ((distanceKm / 25.0) * 60).round().clamp(1, 480);
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    } else {
      final hours = totalMinutes ~/ 60;
      final remainingMins = totalMinutes % 60;
      return remainingMins > 0 ? '$hours hr $remainingMins min' : '$hours hr';
    }
  }

  /// Format distance string e.g., "2.4 km"
  static String formatDistance(double distanceKm) {
    if (distanceKm < 1.0) {
      return '${(distanceKm * 1000).round()} m';
    }
    return '${distanceKm.toStringAsFixed(1)} km';
  }
}
