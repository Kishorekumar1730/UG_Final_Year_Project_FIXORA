import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

enum CustomerLocationState {
  ready,
  loading,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class CustomerReverseGeocode {
  final String formattedAddress;
  final String? locality;
  final String? city;
  final String? state;
  final String? country;
  final String? postalCode;

  const CustomerReverseGeocode({
    required this.formattedAddress,
    this.locality,
    this.city,
    this.state,
    this.country,
    this.postalCode,
  });
}

class CustomerLocationSuggestion {
  final String displayName;
  final double latitude;
  final double longitude;

  const CustomerLocationSuggestion({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });
}

class CustomerLocationSnapshot {
  final CustomerLocationState state;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final CustomerReverseGeocode? address;
  final String? message;

  const CustomerLocationSnapshot({
    required this.state,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.address,
    this.message,
  });

  bool get hasCoordinates =>
      state == CustomerLocationState.ready &&
      latitude != null &&
      longitude != null;
}

/// Real device GPS, permission, and reverse/forward geocoding service for FIXORA Customer App.
class CustomerLocationService {
  static Future<CustomerLocationSnapshot> resolveCurrentLocationWithAddress() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const CustomerLocationSnapshot(
          state: CustomerLocationState.serviceDisabled,
          message:
              'Device GPS is turned off. Enable location services to detect your address.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const CustomerLocationSnapshot(
            state: CustomerLocationState.permissionDenied,
            message:
                'Location permission is needed to detect your service address automatically.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const CustomerLocationSnapshot(
          state: CustomerLocationState.permissionDeniedForever,
          message:
              'Location permission was permanently denied. Open App Settings to enable it.',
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
        return const CustomerLocationSnapshot(
          state: CustomerLocationState.error,
          message:
              'Unable to acquire GPS fix. Please search or enter your address manually.',
        );
      }

      final rev = await reverseGeocode(pos.latitude, pos.longitude);
      return CustomerLocationSnapshot(
        state: CustomerLocationState.ready,
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
        address: rev,
        message: rev == null
            ? 'Coordinates acquired, but address lookup was unavailable.'
            : null,
      );
    } catch (e) {
      debugPrint('[CustomerLocationService] GPS resolution note: $e');
      return const CustomerLocationSnapshot(
        state: CustomerLocationState.error,
        message: 'Could not detect device location. Try again or enter manually.',
      );
    }
  }

  static Future<CustomerReverseGeocode?> reverseGeocode(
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

      return CustomerReverseGeocode(
        formattedAddress: formatted,
        locality: subLocality.isNotEmpty ? subLocality : (locality.isNotEmpty ? locality : null),
        city: city.isNotEmpty ? city : null,
        state: admin.isNotEmpty ? admin : null,
        country: country.isNotEmpty ? country : null,
        postalCode: postal.isNotEmpty ? postal : null,
      );
    } catch (e) {
      debugPrint('[CustomerLocationService] Reverse geocode note: $e');
      return null;
    }
  }

  static Future<List<CustomerLocationSuggestion>> searchLocations(
    String query,
  ) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return [];
    try {
      final locations = await locationFromAddress(trimmed)
          .timeout(const Duration(seconds: 6));
      final results = <CustomerLocationSuggestion>[];
      for (final loc in locations.take(4)) {
        final rev = await reverseGeocode(loc.latitude, loc.longitude);
        results.add(
          CustomerLocationSuggestion(
            displayName: rev?.formattedAddress ?? trimmed,
            latitude: loc.latitude,
            longitude: loc.longitude,
          ),
        );
      }
      return results;
    } catch (e) {
      debugPrint('[CustomerLocationService] Search note: $e');
      return [];
    }
  }

  static Future<void> openLocationSettings() =>
      Geolocator.openLocationSettings();

  static Future<void> openAppSettings() => Geolocator.openAppSettings();
}
