// ============================================================
// 📁 lib/core/services/permission_service.dart
// ============================================================
// Centralized permission handling for location, camera, photos,
// and media/file pickers across iOS and Android.
// ============================================================

import 'dart:io' show Platform;

import 'package:camera/camera.dart' show CameraException;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:geolocator/geolocator.dart';

enum AppPermissionStatus {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  factory PermissionService() => _instance;
  PermissionService._internal();

  /// Checks whether device location services are enabled, then checks and
  /// sequentially requests location permission if currently denied.
  Future<AppPermissionStatus> ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return AppPermissionStatus.serviceDisabled;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return AppPermissionStatus.granted;
      case LocationPermission.deniedForever:
        return AppPermissionStatus.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return AppPermissionStatus.denied;
    }
  }

  /// Opens the app's system settings page.
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }

  /// Opens system location settings on Android, or falls back to app settings
  /// on iOS where direct navigation to system location settings is restricted.
  Future<bool> openLocationSettings() async {
    if (!kIsWeb && Platform.isIOS) {
      return await Geolocator.openAppSettings();
    }
    return await Geolocator.openLocationSettings();
  }

  ({String code, String? message})? _extractError(Object error) {
    if (error is CameraException) {
      return (code: error.code, message: error.description);
    }
    if (error is PlatformException) {
      return (code: error.code, message: error.message);
    }
    return null;
  }

  /// Returns true if [error] is a [CameraException] or [PlatformException]
  /// caused by denied or restricted camera, photo library, microphone, or storage permissions.
  bool isPermissionDeniedError(Object error) {
    final extracted = _extractError(error);
    if (extracted == null) return false;
    final code = extracted.code.toLowerCase();
    return code.contains('denied') ||
        code.contains('restricted') ||
        code.contains('permission');
  }

  /// Maps a [CameraException] or [PlatformException] from `camera`, `image_picker`,
  /// or `file_picker` into a user-friendly message.
  String classifyMediaException(Object error) {
    final extracted = _extractError(error);
    if (extracted == null) {
      return error.toString();
    }

    final code = extracted.code.toLowerCase();
    if (code.contains('camera')) {
      return 'Camera access is denied. Please enable camera permission in Settings.';
    }
    if (code.contains('photo') ||
        code.contains('gallery') ||
        code.contains('media') ||
        code.contains('storage')) {
      return 'Photo library access is denied. Please enable photo permission in Settings.';
    }
    if (code.contains('audio') || code.contains('microphone')) {
      return 'Microphone access is denied. Please enable microphone permission in Settings.';
    }
    if (code.contains('denied') ||
        code.contains('restricted') ||
        code.contains('permission')) {
      return 'Required permission was denied. Please enable access in Settings.';
    }

    return extracted.message ?? 'An unexpected device error occurred.';
  }
}
