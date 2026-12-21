// 📁 lib/core/config/app_config.dart

import 'package:flutter/foundation.dart';

class AppConfig {
  // LIVE SERVER CONFIGURATION (Active)
  static const bool useLiveServer = true;

  // LOCAL DEVELOPMENT CONFIGURATION (Commented for reference, do not delete)
  // static const bool useLiveServer = false;
  // static const bool useLiveServer = bool.fromEnvironment(
  //   'USE_LIVE_SERVER',
  //   defaultValue: false,
  // );

  static const String liveDomain = 'https://aidchrmis.in';
  static const String localIp = '192.168.0.237';

  static String get apiBaseUrl {
    if (useLiveServer) {
      return '$liveDomain/public/api';
    }
    if (kIsWeb) {
      return 'http://localhost:8000/api';
    } else {
      return 'http://$localIp:8000/api';
    }
  }

  static String get leaveApiBaseUrl {
    if (useLiveServer) {
      return '$liveDomain/leave/public/api';
    }
    if (kIsWeb) {
      return 'http://localhost:8001/api';
    } else {
      return 'http://$localIp:8001/api';
    }
  }

  static String get financeBaseUrl {
    if (useLiveServer) {
      return '$liveDomain/finance/public';
    }
    if (kIsWeb) {
      return 'http://localhost:8003';
    } else {
      return 'http://$localIp:8003';
    }
  }

  // Other configs
  static const int connectionTimeout = 30;
  static const int receiveTimeout = 30;
}