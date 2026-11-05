// ============================================================
// 📁 lib/core/services/location_service.dart
// ============================================================
// Service for handling actual location operations using geolocator
// ============================================================

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  Future<bool> checkLocationServices() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  Future<bool> requestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }
    
    if (permission == LocationPermission.deniedForever) return false;
    
    return true;
  }

  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }

  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  Future<Map<String, dynamic>> getCurrentLocation() async {
    try {
      final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        final lastPos = await Geolocator.getLastKnownPosition();
        if (lastPos != null) {
          return {
            'latitude': lastPos.latitude,
            'longitude': lastPos.longitude,
            'address': 'Current Location',
          };
        }
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
          final lastPos = await Geolocator.getLastKnownPosition();
          if (lastPos != null) {
            return {
              'latitude': lastPos.latitude,
              'longitude': lastPos.longitude,
              'address': 'Current Location',
            };
          }
        }
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 4),
          ),
        );
      } catch (_) {
        position = await Geolocator.getLastKnownPosition();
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
