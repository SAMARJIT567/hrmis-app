// ============================================================
// 📁 lib/core/services/location_service.dart
// ============================================================
// Service for handling actual location operations using geolocator
// ============================================================

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'permission_service.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  final PermissionService _permissionService = PermissionService();

  Future<bool> checkLocationServices() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Checks location services and permissions sequentially, returning the
  /// resulting [AppPermissionStatus].
  Future<AppPermissionStatus> getPermissionStatus() async {
    return await _permissionService.ensureLocationPermission();
  }

  Future<bool> requestPermission() async {
    final status = await _permissionService.ensureLocationPermission();
    return status == AppPermissionStatus.granted;
  }

  Future<bool> openAppSettings() async {
    return await _permissionService.openAppSettings();
  }

  Future<bool> openLocationSettings() async {
    return await _permissionService.openLocationSettings();
  }

  Future<Position?> _safeGetLastKnownPosition() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      // getLastKnownPosition is unsupported or can throw on some iOS versions
      return null;
    }
  }

  Future<Map<String, dynamic>> getCurrentLocation() async {
    try {
      final status = await _permissionService.ensureLocationPermission();
      if (status != AppPermissionStatus.granted) {
        final lastPos = await _safeGetLastKnownPosition();
        if (lastPos != null) {
          return {
            'latitude': lastPos.latitude,
            'longitude': lastPos.longitude,
            'address': 'Current Location',
          };
        }
        return {
          'latitude': 0.0,
          'longitude': 0.0,
          'address': 'Unknown Location',
        };
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {
        position = await _safeGetLastKnownPosition();
      }

      if (position != null) {
        return {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'address': 'Current Location',
        };
      }
      return {
        'latitude': 0.0,
        'longitude': 0.0,
        'address': 'Unknown Location',
      };
    } catch (e) {
      debugPrint('❌ Failed to get location: $e');
      return {
        'latitude': 0.0,
        'longitude': 0.0,
        'address': 'Unknown Location',
      };
    }
  }

  double calculateDistance({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    // Returns distance in KM
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000;
  }
}
