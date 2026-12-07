import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

enum LocationAccessState {
  ready,
  loading,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class ReverseGeocodeResult {
  final String formattedAddress;
  final String? subLocality;
  final String? locality;
  final String? city;
  final String? district;
  final String? state;
  final String? country;
  final String? postalCode;

  const ReverseGeocodeResult({
    required this.formattedAddress,
    this.subLocality,
    this.locality,
    this.city,
    this.district,
    this.state,
    this.country,
    this.postalCode,
  });

  /// Generates clean, real locality/sector suggestions from the detected placemark.
  List<String> get sectorSuggestions {
    final items = <String>[];
    void addUnique(String? value) {
      final v = (value ?? '').trim();
      if (v.isNotEmpty && !items.contains(v)) {
        items.add(v);
      }
    }

    if ((subLocality ?? '').trim().isNotEmpty && (city ?? '').trim().isNotEmpty) {
      addUnique('${subLocality!.trim()}, ${city!.trim()}');
    }
    if ((locality ?? '').trim().isNotEmpty && (state ?? '').trim().isNotEmpty) {
      addUnique('${locality!.trim()}, ${state!.trim()}');
    }
    addUnique(subLocality);
    addUnique(locality);
    addUnique(district);
    addUnique(city);
    return items;
  }
}

class LocationSearchSuggestion {
  final String displayName;
  final double latitude;
  final double longitude;
  final ReverseGeocodeResult? details;

  const LocationSearchSuggestion({
    required this.displayName,
    required this.latitude,
    required this.longitude,
    this.details,
  });
}

class LocationSnapshot {
  final LocationAccessState state;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final DateTime? timestamp;
  final ReverseGeocodeResult? address;
  final String? message;

  const LocationSnapshot({
    required this.state,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.timestamp,
    this.address,
    this.message,
  });

  bool get hasCoordinates =>
      state == LocationAccessState.ready &&
      latitude != null &&
      longitude != null;
}

/// Real device GPS, permission, and geocoding service for FIXORA Expert.
/// Uses `geolocator` + `geocoding` with battery-conscious distance filtering and clean error states.
class LocationService {
  static Future<LocationSnapshot> resolveCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationSnapshot(
          state: LocationAccessState.serviceDisabled,
          message:
              'Device location services (GPS) are turned off. Enable GPS to detect your location.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationSnapshot(
            state: LocationAccessState.permissionDenied,
            message:
                'Location permission is required to detect your current area and match nearby requests.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationSnapshot(
          state: LocationAccessState.permissionDeniedForever,
          message:
              'Location permission was permanently denied. Open App Settings to grant location access.',
        );
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) {
        return const LocationSnapshot(
          state: LocationAccessState.error,
          message:
              'Unable to acquire GPS fix right now. Move to an open area or enter your location manually.',
        );
      }

      return LocationSnapshot(
        state: LocationAccessState.ready,
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
        timestamp: pos.timestamp,
      );
    } catch (e) {
      debugPrint('[LocationService] Location resolution note: $e');
      return const LocationSnapshot(
        state: LocationAccessState.error,
        message: 'Could not retrieve device location. Tap retry or search manually.',
      );
    }
  }

  /// Resolves real GPS coordinates AND reverse-geocodes them into a readable address.
  static Future<LocationSnapshot> resolveCurrentLocationWithAddress() async {
    final gps = await resolveCurrentLocation();
    if (!gps.hasCoordinates) return gps;

    final geocode = await reverseGeocode(gps.latitude!, gps.longitude!);
    return LocationSnapshot(
      state: gps.state,
      latitude: gps.latitude,
      longitude: gps.longitude,
      accuracyMeters: gps.accuracyMeters,
      timestamp: gps.timestamp,
      address: geocode,
      message: geocode == null
          ? 'Coordinates acquired, but address lookup was unavailable.'
          : null,
    );
  }

  /// Converts latitude/longitude into a readable address using native Geocoder.
  static Future<ReverseGeocodeResult?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 6));
      if (placemarks.isEmpty) return null;

      final p = placemarks.first;
      final subLocality = (p.subLocality ?? '').trim();
      final locality = (p.locality ?? '').trim();
      final subAdmin = (p.subAdministrativeArea ?? '').trim();
      final admin = (p.administrativeArea ?? '').trim();
      final country = (p.country ?? '').trim();
      final postal = (p.postalCode ?? '').trim();

      final city = locality.isNotEmpty ? locality : subAdmin;
      final parts = <String>[
        if (subLocality.isNotEmpty) subLocality,
        if (city.isNotEmpty && city != subLocality) city,
        if (admin.isNotEmpty && admin != city) admin,
        if (country.isNotEmpty) country,
      ];

      final formatted = parts.isNotEmpty
          ? parts.join(', ')
          : '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';

      return ReverseGeocodeResult(
        formattedAddress: formatted,
        subLocality: subLocality.isNotEmpty ? subLocality : null,
        locality: locality.isNotEmpty ? locality : null,
        city: city.isNotEmpty ? city : null,
        district: subAdmin.isNotEmpty ? subAdmin : null,
        state: admin.isNotEmpty ? admin : null,
        country: country.isNotEmpty ? country : null,
        postalCode: postal.isNotEmpty ? postal : null,
      );
    } catch (e) {
      debugPrint('[LocationService] Reverse geocode note: $e');
      return null;
    }
  }

  /// Searches real addresses/localities/cities via forward geocoding.
  static Future<List<LocationSearchSuggestion>> searchLocations(
    String query,
  ) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return [];
    try {
      final locations = await locationFromAddress(trimmed)
          .timeout(const Duration(seconds: 6));
      final results = <LocationSearchSuggestion>[];
      for (final loc in locations.take(4)) {
        final rev = await reverseGeocode(loc.latitude, loc.longitude);
        results.add(
          LocationSearchSuggestion(
            displayName: rev?.formattedAddress ?? trimmed,
            latitude: loc.latitude,
            longitude: loc.longitude,
            details: rev,
          ),
        );
      }
      return results;
    } catch (e) {
      debugPrint('[LocationService] Forward geocode search note: $e');
      return [];
    }
  }

  /// Battery-conscious position stream (updates only when moving >= 25m).
  static Stream<Position> watchPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 25,
      ),
    );
  }

  static Future<void> openLocationSettings() =>
      Geolocator.openLocationSettings();

  static Future<void> openAppSettings() => Geolocator.openAppSettings();

  /// Straight-line (Haversine) distance in kilometers between two coordinates.
  static double calculateStraightLineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return double.parse((r * c).toStringAsFixed(2));
  }

  static double _toRad(double deg) => deg * (math.pi / 180.0);
}
