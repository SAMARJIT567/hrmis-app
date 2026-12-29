// 📁 lib/core/services/api_service.dart

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import 'device_info_service.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static VoidCallback? onUnauthorized;

  late final Dio _dio;        // Client for HRMIS (Port 8000)
  late final Dio _leaveDio;   // Client for Leave (Port 8001)

  String? _customBaseUrl;

  String get baseUrl => _customBaseUrl ?? AppConfig.apiBaseUrl;
  String get leaveBaseUrl {
    if (_customBaseUrl != null) {
      return _getLeaveUrlFromMainUrl(_customBaseUrl!);
    }
    return AppConfig.leaveApiBaseUrl;
  }

  String _getLeaveUrlFromMainUrl(String mainUrl) {
    try {
      if (mainUrl.contains('aidchrmis.in')) {
        return 'https://aidchrmis.in/leave/public/api';
      }
      final uri = Uri.parse(mainUrl);
      if (uri.port == 8000) {
        return uri.replace(port: 8001).toString();
      }
      return mainUrl.replaceAll(':8000', ':8001');
    } catch (_) {
      return AppConfig.leaveApiBaseUrl;
    }
  }

  String get financeBaseUrl {
    if (_customBaseUrl != null) {
      return _getFinanceUrlFromMainUrl(_customBaseUrl!);
    }
    return AppConfig.financeBaseUrl;
  }

  String _getFinanceUrlFromMainUrl(String mainUrl) {
    try {
      if (mainUrl.contains('aidchrmis.in')) {
        return 'https://aidchrmis.in/finance/public';
      }
      final uri = Uri.parse(mainUrl);
      if (uri.port == 8000) {
        return uri.replace(port: 8003, path: '').toString().replaceAll(RegExp(r'/+$'), '');
      }
      return mainUrl.replaceAll(':8000', ':8003').replaceAll(RegExp(r'/api/?$'), '').replaceAll(RegExp(r'/+$'), '');
    } catch (_) {
      return AppConfig.financeBaseUrl;
    }
  }

  void updateBaseUrl(String newUrl) {
    _customBaseUrl = newUrl;
    _dio.options.baseUrl = newUrl;
    
    final leaveUrl = _getLeaveUrlFromMainUrl(newUrl);
    _leaveDio.options.baseUrl = leaveUrl;
    
    log('Main API Base URL updated to: $newUrl');
    log('Leave API Base URL updated to: $leaveUrl');
  }

  Future<void>? _initFuture;

  Future<void> init() => _initFuture ??= _doInit();

  Future<void> _doInit() async {
    // 1. Initialize Main Dio (Port 8000)
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // 2. Initialize Leave Dio (Port 8001)
    _leaveDio = Dio(BaseOptions(
      baseUrl: leaveBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Accept': 'application/json',
      },
    ));

    // Setup Interceptors for both
    _setupInterceptors(_dio);
    _setupInterceptors(_leaveDio);

    // Load custom URL for main API if saved before any provider fires requests
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString('custom_api_url');
      if (savedUrl != null && savedUrl.isNotEmpty) {
        if (AppConfig.useLiveServer && (savedUrl.contains('192.168.') || savedUrl.contains('localhost'))) {
          await prefs.remove('custom_api_url');
          return;
        }
        if (!AppConfig.useLiveServer && savedUrl.contains('aidchrmis.in')) {
          await prefs.remove('custom_api_url');
          return;
        }
        updateBaseUrl(savedUrl);
      }
    } catch (e) {
      log('Error loading custom API URL: $e');
    }
  }

  void _setupInterceptors(Dio dioInstance) {
    // Logging Interceptor (Minimal to prevent lag)
    if (kDebugMode) {
      dioInstance.interceptors.add(LogInterceptor(
        request: false,
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: false,
        error: true, // Show only errors
      ));
    }

    // Token Interceptor
    dioInstance.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        options.headers['Accept'] = 'application/json';
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('jwt_token');
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        // Keep session active until the user explicitly logs out.
        return handler.next(error);
      },
    ));
  }

  // ─── MAIN API METHODS (Port 8000) ──────────────────────────────
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final deviceDetails = await DeviceInfoService.getDeviceDetails();
      final response = await _dio.post(
        '/login',
        data: {
          'email': email,
          'password': password,
          'device_id': deviceDetails.deviceId,
          'device_name': deviceDetails.deviceName,
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    try {
      final response = await _dio.get('/profile');
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getMasterData() async {
    try {
      final response = await _dio.get('/get-master-data');
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getAttendance({String? month, String? year}) async {
    try {
      final Map<String, dynamic> queryParams = {};
      if (month != null) queryParams['month'] = month;
      if (year != null) queryParams['year'] = year;

      final response = await _leaveDio.get('/attendance', queryParameters: queryParams);
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> markAttendance({
    required String type,
    double? latitude,
    double? longitude,
    String? imagePath,
    String? zoneId,
  }) async {
    try {
      final deviceDetails = await DeviceInfoService.getDeviceDetails();
      final Map<String, dynamic> fields = {
        'type': type,
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': DateTime.now().toString().substring(0, 19),
        'zone_id': zoneId ?? '1',
        'device_id': deviceDetails.deviceId,
        'device_name': deviceDetails.deviceName,
        'imei': deviceDetails.deviceId,
        'status': 'verified',
      };

      FormData formData = FormData.fromMap(fields);

      if (imagePath != null && imagePath.isNotEmpty) {
        final filename = imagePath.split(RegExp(r'[\\/]')).last;
        formData.files.add(MapEntry(
          'image',
          await MultipartFile.fromFile(
            imagePath,
            filename: filename,
          ),
        ));
      }

      final response = await _leaveDio.post(
        '/submit-attendance',
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
        ),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getZones({bool all = false}) async {
    try {
      final response = await _leaveDio.get('/zones', queryParameters: all ? {'all': 'true'} : null);
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>?> getLeaveUser() async {
    try {
      final response = await _leaveDio.get('/user');
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('⚠️ [ApiService] getLeaveUser error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> requestDeviceChange({required String reason}) async {
    try {
      final deviceDetails = await DeviceInfoService.getDeviceDetails();
      final response = await _dio.post(
        '/request-device-change',
        data: {
          'reason': reason,
          'new_device_id': deviceDetails.deviceId,
          'new_device_name': deviceDetails.deviceName,
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getAddressChangeRequests() async {
    try {
      final response = await _dio.get('/address-change-requests');
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
      return {'success': false};
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> submitAddressChangeRequest(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post(
        '/address-change-requests',
        data: payload,
      );
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
      return {'success': true, 'message': 'Address change request submitted.'};
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  String getLeaveFileUrl(String relativePath) {
    if (relativePath.startsWith('http://') || relativePath.startsWith('https://')) {
      return relativePath;
    }
    final cleanPath = relativePath.startsWith('/') ? relativePath.substring(1) : relativePath;
    final base = leaveBaseUrl.replaceAll(RegExp(r'/api/?$'), '');
    return '$base/$cleanPath';
  }

  // ─── LEAVE API METHODS (Port 8001) ──────────────────────────────
  Future<Map<String, dynamic>> applyLeave({
    required String employeeId,
    required String leaveType,
    required String formDate,
    required String toDate,
    required String reason,
    double? days,
    String? isHalfDay,
    String? halfDayDate,
    String? halfDayType,
    String? filePath,
    String? fileName,
    String? prefixFromDate,
    String? prefixToDate,
    String? suffixFromDate,
    String? suffixToDate,
    bool isLeavingHq = false,
    String? leavingLocation,
    String? alternatePhoneNumber,
    String? childName,
    String? birthdate,
    String? birthAttachmentPath,
    String? birthAttachmentName,
    String? tourAdvance,
    String? tourResponsibilityScope,
    String? tourSecondaryZoneId,
    String? editableId,
  }) async {
    try {
      final bool halfDayFlag = isHalfDay == 'yes';
      final bool hasMainFile = filePath != null && filePath.isNotEmpty;
      final bool hasBirthFile = birthAttachmentPath != null && birthAttachmentPath.isNotEmpty;

      final Map<String, dynamic> fields = {
        'employee_id': employeeId,
        'leave_type': leaveType,
        'form_date': formDate,
        'to_date': toDate,
        'reason': reason,
        if (days != null) 'days': days,
        if (halfDayFlag) ...{
          'is_half_day': 'yes',
          'half_day': halfDayDate ?? formDate,
          'half_day_type': halfDayType ?? 'first_half',
        },
        if (prefixFromDate != null && prefixFromDate.isNotEmpty) 'prefix_from_date': prefixFromDate,
        if (prefixToDate != null && prefixToDate.isNotEmpty) 'prefix_to_date': prefixToDate,
        if (suffixFromDate != null && suffixFromDate.isNotEmpty) 'suffix_from_date': suffixFromDate,
        if (suffixToDate != null && suffixToDate.isNotEmpty) 'suffix_to_date': suffixToDate,
        if (isLeavingHq) ...{
          'is_leaving_hq': '1',
          if (leavingLocation != null && leavingLocation.isNotEmpty) 'leaving_location': leavingLocation,
          if (alternatePhoneNumber != null && alternatePhoneNumber.isNotEmpty) 'alternate_phone_number': alternatePhoneNumber,
        },
        if (childName != null && childName.isNotEmpty) 'child_name': childName,
        if (birthdate != null && birthdate.isNotEmpty) 'birthdate': birthdate,
        if (tourAdvance != null && tourAdvance.isNotEmpty) 'tour_advance': tourAdvance,
        if (tourResponsibilityScope != null && tourResponsibilityScope.isNotEmpty) 'tour_responsibility_scope': tourResponsibilityScope,
        if (tourSecondaryZoneId != null && tourSecondaryZoneId.isNotEmpty) 'tour_secondary_zone_id': tourSecondaryZoneId,
        if (editableId != null && editableId.isNotEmpty) 'editable_id': editableId,
      };

      dynamic data;
      if (hasMainFile || hasBirthFile) {
        if (hasMainFile) {
          fields['attachment'] = await MultipartFile.fromFile(
            filePath,
            filename: fileName ?? filePath.split(RegExp(r'[\\/]')).last,
          );
        }
        if (hasBirthFile) {
          fields['attachment_birth'] = await MultipartFile.fromFile(
            birthAttachmentPath,
            filename: birthAttachmentName ?? birthAttachmentPath.split(RegExp(r'[\\/]')).last,
          );
        }
        data = FormData.fromMap(fields);
      } else {
        data = fields;
      }

      final response = await _leaveDio.post(
        '/apply',
        data: data,
      );
      if (response.data is Map<String, dynamic>) {
        return response.data;
      }
      if (response.data is String) {
        final rawStr = response.data as String;
        final extracted = _extractLaravelErrorMessage(rawStr);
        if (extracted != null) {
          return {'status': 'error', 'message': extracted};
        }
      }
      return {
        'status': 'error',
        'message': 'Application could not be saved. This usually happens if you already have an application for these dates or balance is insufficient.',
      };
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  String? _extractLaravelErrorMessage(String htmlOrText) {
    final alertMatch = RegExp(
      r'''<div[^>]*class=["'][^"']*alert[^"']*alert-danger[^"']*["'][^>]*>([\s\S]*?)</div>''',
      caseSensitive: false,
    ).firstMatch(htmlOrText);
    if (alertMatch != null) {
      final cleaned = alertMatch
          .group(1)!
          .replaceAll(RegExp(r'<[^>]*>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll('&times;', '')
          .replaceAll('×', '')
          .trim();
      if (cleaned.isNotEmpty) return cleaned;
    }

    final str = htmlOrText.toLowerCase();
    if (str.contains('already applied')) {
      return 'Leave or Tour is already applied for these selected dates. Please choose different dates.';
    }
    if (str.contains('leave not available') || str.contains('not available')) {
      return 'Insufficient leave balance. You do not have enough days available for this leave type.';
    }
    if (str.contains('minimum allowed')) {
      final m = RegExp(r'minimum allowed leave is\s*[\d.]+', caseSensitive: false).firstMatch(htmlOrText);
      return m != null ? m.group(0)! : 'Requested leave duration is below the minimum allowed days.';
    }
    if (str.contains('maximum allowed')) {
      final m = RegExp(r'maximum allowed leave is\s*[\d.]+', caseSensitive: false).firstMatch(htmlOrText);
      return m != null ? m.group(0)! : 'Requested leave duration exceeds the maximum allowed days.';
    }
    if (str.contains('restricted holiday')) {
      return 'Selected date is not a restricted holiday.';
    }
    if (str.contains('birth certificate')) {
      return 'Birth Certificate is mandatory for this leave type.';
    }
    if (str.contains('medical certificate is mandatory') || str.contains('certificate is mandatory')) {
      return 'Supporting document is mandatory for this application.';
    }
    if (str.contains('prefix')) {
      return 'Invalid Prefix Holiday dates. Prefix dates must be continuous holidays/weekends immediately before From Date.';
    }
    if (str.contains('suffix')) {
      return 'Invalid Suffix Holiday dates. Suffix dates must be continuous holidays/weekends immediately after To Date.';
    }
    if (str.contains('past dates') || str.contains('backdate') || str.contains('back_date')) {
      return 'You cannot apply for leave for past dates as per policy.';
    }
    return null;
  }

  Future<Map<String, dynamic>> getLeaveBalance() async {
    try {
      final response = await _leaveDio.get('/leave/balance');
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getLeaves() async {
    try {
      final response = await _leaveDio.get('/leaves');
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<double?> calculateDaysFromApi({
    required String fromDate,
    required String toDate,
    required String leaveTypeId,
    bool isHalfDay = false,
  }) async {
    final int parsedLeaveTypeId = int.tryParse(leaveTypeId.trim()) ?? 1;
    final payload = {
      'from_date': fromDate,
      'to_date': toDate,
      'leave_type_id': parsedLeaveTypeId,
      'is_half_day': isHalfDay ? 'yes' : 'no',
    };

    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _leaveDio.post(
          '/calculate-days',
          data: payload,
          options: Options(
            headers: {'Accept': 'application/json'},
            contentType: Headers.jsonContentType,
          ),
        );

        if (response.data != null && response.data is Map) {
          final dataMap = response.data as Map;
          final totalDaysVal = dataMap['data']?['total_days'] ?? dataMap['total_days'];
          if (totalDaysVal != null) {
            return double.tryParse(totalDaysVal.toString());
          }
        }
        return null;
      } on DioException catch (e) {
        final isTransient = e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.connectionError;
        debugPrint('calculateDaysFromApi DioException (attempt ${attempt + 1}): ${e.response?.statusCode} ${e.message}');
        if (attempt == 0 && isTransient) {
          await Future.delayed(const Duration(milliseconds: 400));
          continue;
        }
        return null;
      } catch (e) {
        debugPrint('calculateDaysFromApi error: $e');
        return null;
      }
    }
    return null;
  }

  // ─── FINANCE METHODS (Port 8003) ────────────────────────────────
  static String? _financeCookieCache;
  static Map<String, dynamic>? _tourContextCache;
  static String? _tourContextCacheToken;
  static Map<String, String>? _fullHolidayNamesCache;
  static String? _fullHolidayCacheToken;

  static void clearFinanceSession() {
    _financeCookieCache = null;
  }

  static void clearTourContextCache() {
    _tourContextCache = null;
    _tourContextCacheToken = null;
    _fullHolidayNamesCache = null;
    _fullHolidayCacheToken = null;
  }

  /// Fetches the backend's `fullHolidayNamesMap` (`YYYY-MM-DD -> Holiday Name`)
  /// from the Leave web form without modifying backend files.
  Future<Map<String, String>> fetchFullHolidayNamesMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';
      if (token.isEmpty) return {};
      if (_fullHolidayNamesCache != null && _fullHolidayCacheToken == token) {
        return _fullHolidayNamesCache!;
      }

      final baseWebUrl = leaveBaseUrl.replaceAll(RegExp(r'/api/?$'), '');
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        followRedirects: false,
        validateStatus: (status) => status != null && status < 500,
      ));

      final res = await dio.get(
        '$baseWebUrl/apply',
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      if (res.statusCode != 200) return {};

      final html = res.data?.toString() ?? '';
      final match = RegExp(
        r'var\s+fullHolidayNamesMap\s*=\s*(\{[\s\S]*?\})\s*;',
      ).firstMatch(html);
      if (match == null) return {};

      final decoded = jsonDecode(match.group(1)!);
      if (decoded is Map) {
        final result = decoded.map(
          (k, v) => MapEntry(k.toString(), v?.toString() ?? 'Holiday'),
        );
        _fullHolidayNamesCache = result;
        _fullHolidayCacheToken = token;
        return result;
      }
      return {};
    } catch (e) {
      debugPrint('⚠️ fetchFullHolidayNamesMap error: $e');
      return {};
    }
  }

  /// Fetches whether the current user has both Primary and Secondary Tour
  /// Responsibilities configured on the backend by inspecting the web form.
  Future<Map<String, dynamic>> fetchTourResponsibilityContext() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';
      if (token.isEmpty) {
        return {'has_both': false, 'secondary_zones': <Map<String, String>>[]};
      }
      if (_tourContextCache != null && _tourContextCacheToken == token) {
        return _tourContextCache!;
      }

      final baseWebUrl = leaveBaseUrl.replaceAll(RegExp(r'/api/?$'), '');
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        followRedirects: false,
        validateStatus: (status) => status != null && status < 500,
      ));

      // Use Authorization: Bearer so AuthenticateJWT authenticates without
      // stripping ?type=tour via redirect()->to($request->url()).
      final res = await dio.get(
        '$baseWebUrl/apply',
        queryParameters: {'type': 'tour'},
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Authorization': 'Bearer $token'},
        ),
      );

      final html = res.data?.toString() ?? '';
      final isLoginPage = html.contains('name="emp_code"') ||
          html.contains('id="loginForm"');
      if (isLoginPage || res.statusCode != 200) {
        return {'has_both': false, 'secondary_zones': <Map<String, String>>[]};
      }

      final hasBoth = html.contains('id="tour_responsibility_scope"') ||
          html.contains("id='tour_responsibility_scope'") ||
          html.contains('name="tour_responsibility_scope"');

      final List<Map<String, String>> secondaryZones = [];
      if (hasBoth) {
        final selectMatch = RegExp(
          r'''<select[^>]*name=["']tour_secondary_zone_id["'][^>]*>([\s\S]*?)</select>''',
          caseSensitive: false,
        ).firstMatch(html);

        if (selectMatch != null) {
          final optionsHtml = selectMatch.group(1) ?? '';
          final optionMatches = RegExp(
            r'''<option[^>]*value=["'](\d+)["'][^>]*>([\s\S]*?)</option>''',
            caseSensitive: false,
          ).allMatches(optionsHtml);
          for (final m in optionMatches) {
            final id = m.group(1)?.trim() ?? '';
            final name = (m.group(2) ?? '').replaceAll(RegExp(r'<[^>]*>'), '').trim();
            if (id.isNotEmpty && name.isNotEmpty) {
              secondaryZones.add({'id': id, 'name': name});
            }
          }
        } else {
          final hiddenMatch = RegExp(
            r'''<input[^>]*name=["']tour_secondary_zone_id["'][^>]*value=["'](\d+)["']''',
            caseSensitive: false,
          ).firstMatch(html);
          if (hiddenMatch != null) {
            final id = hiddenMatch.group(1)?.trim() ?? '';
            String zoneName = 'Secondary Zone';
            final secOptMatch = RegExp(
              r'''<option[^>]*value=["']secondary["'][^>]*>([\s\S]*?)</option>''',
              caseSensitive: false,
            ).firstMatch(html);
            if (secOptMatch != null) {
              final optText = (secOptMatch.group(1) ?? '')
                  .replaceAll(RegExp(r'\s+'), ' ')
                  .trim();
              final parenMatch = RegExp(r'\(([^)]+)\)').firstMatch(optText);
              if (parenMatch != null && (parenMatch.group(1)?.trim().isNotEmpty ?? false)) {
                zoneName = parenMatch.group(1)!.trim();
              }
            }
            if (id.isNotEmpty) {
              secondaryZones.add({'id': id, 'name': zoneName});
            }
          }
        }
      }

      final result = <String, dynamic>{
        'has_both': hasBoth,
        'secondary_zones': secondaryZones,
      };
      _tourContextCache = result;
      _tourContextCacheToken = token;
      return result;
    } catch (e) {
      debugPrint('⚠️ fetchTourResponsibilityContext error: $e');
      return {'has_both': false, 'secondary_zones': <Map<String, String>>[]};
    }
  }

  Future<String> fetchPayslipHtml({required int month, required int year, bool isRetry = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';

      final client = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Accept': 'text/html,application/xhtml+xml',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      ));

      // Obtain session cookies once if not already cached
      if (_financeCookieCache == null || _financeCookieCache!.isEmpty) {
        if (token.isNotEmpty) {
          try {
            final authRes = await client.get(
              '$financeBaseUrl/pay-slip-indi?token=$token',
              options: Options(
                responseType: ResponseType.plain,
                followRedirects: false,
                validateStatus: (s) => s != null && s < 500,
              ),
            );
            final setCookies = authRes.headers['set-cookie'] ?? [];
            if (setCookies.isNotEmpty) {
              _financeCookieCache = setCookies
                  .map((c) => c.split(';').first.trim())
                  .where((c) => c.isNotEmpty)
                  .join('; ');
              debugPrint('🔑 [Payslip] Obtained finance session cookie');
            }
          } catch (e) {
            debugPrint('⚠️ [Payslip] Error establishing session cookie: $e');
          }
        }
      }

      final hasCookie = _financeCookieCache != null && _financeCookieCache!.isNotEmpty;
      final url = hasCookie
          ? '$financeBaseUrl/pay-slip-indi?month=$month&year=$year'
          : '$financeBaseUrl/pay-slip-indi?token=$token&month=$month&year=$year';

      debugPrint('🔍 [Payslip] Fetching: $url');
      final response = await client.get(
        url,
        options: Options(
          responseType: ResponseType.plain,
          followRedirects: false,
          validateStatus: (s) => s != null && s < 500,
          headers: {
            if (hasCookie) 'Cookie': _financeCookieCache!,
          },
        ),
      );
      if (response.statusCode == 302) {
        final loc = response.headers.value('location') ?? '';
        if (hasCookie && !isRetry && loc.contains('login')) {
          _financeCookieCache = null;
          return fetchPayslipHtml(month: month, year: year, isRetry: true);
        }
        return '';
      }

      final html = response.data?.toString() ?? '';

      // If session expired (login page returned), clear cache and retry at most once
      if (hasCookie && !isRetry && (html.contains('name="password"') || html.contains('Sign in to your account'))) {
        _financeCookieCache = null;
        return fetchPayslipHtml(month: month, year: year, isRetry: true);
      }

      // If server returned login redirect or ungenerated month message
      if (html.isEmpty ||
          html.contains('name="password"') ||
          html.contains('Sign in to your account') ||
          html.contains('Salary Not Generated') ||
          html.contains('Please select a Month and Year') ||
          html.contains('Attempt to read property &quot;month&quot; on null')) {
        debugPrint('ℹ️ [Payslip] Month $month/$year: Not generated or invalid');
        return '';
      }

      debugPrint('✅ [Payslip] Loaded payslip HTML (${html.length} chars) for $month/$year');
      return html;
    } on DioException catch (e) {
      debugPrint('ℹ️ [Payslip] DioException for $month/$year: ${e.response?.statusCode}');
      return '';
    }
  }

  Future<int> _resolveCurrentEmpId(SharedPreferences prefs, String token, {int? empId}) async {
    int targetEmpId = empId ?? 0;
    if (targetEmpId <= 0 && token.isNotEmpty) {
      try {
        final parts = token.split('.');
        if (parts.length == 3) {
          final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
          final Map<String, dynamic> data = jsonDecode(payload);
          targetEmpId = int.tryParse(data['sub']?.toString() ?? '') ?? 0;
        }
      } catch (_) {}
    }
    if (targetEmpId <= 0) {
      final userDataStr = prefs.getString('user_data');
      if (userDataStr != null && userDataStr.isNotEmpty) {
        try {
          final Map<String, dynamic> uMap = jsonDecode(userDataStr);
          targetEmpId = int.tryParse((uMap['user_id'] ?? uMap['id'])?.toString() ?? '') ?? 0;
        } catch (_) {}
      }
    }
    return targetEmpId;
  }

  /// Fetches the latest (month, year) that has a generated salary slip in 1 fast JSON call.
  Future<Map<String, int>?> fetchLatestGeneratedPayslipPeriod() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';
      final targetEmpId = await _resolveCurrentEmpId(prefs, token);
      if (targetEmpId <= 0) return null;

      final client = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      ));
      final tokenParam = token.isNotEmpty ? '?token=$token' : '';
      final listRes = await client.get('$financeBaseUrl/employee-salary-transactions/$targetEmpId$tokenParam');
      if (listRes.data == null || listRes.data['success'] != true) return null;

      final List list = listRes.data['data'] ?? [];
      int bestScore = -1;
      int? bestMonth;
      int? bestYear;
      for (final it in list) {
        final m = int.tryParse(it['month']?.toString() ?? '');
        final y = int.tryParse(it['year']?.toString() ?? '');
        if (m != null && y != null && m >= 1 && m <= 12) {
          final score = y * 100 + m;
          if (score > bestScore) {
            bestScore = score;
            bestMonth = m;
            bestYear = y;
          }
        }
      }
      if (bestMonth != null && bestYear != null) {
        return {'month': bestMonth, 'year': bestYear};
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Fetches individual claims and deductions line items from finance API directly
  Future<Map<String, List<Map<String, String>>>> fetchPayslipBreakdown({
    required int month,
    required int year,
    int? empId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';

      final int targetEmpId = await _resolveCurrentEmpId(prefs, token, empId: empId);
      if (targetEmpId <= 0) return {'earnings': [], 'deductions': []};

      final client = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      ));

      final tokenParam = token.isNotEmpty ? '?token=$token' : '';
      final listRes = await client.get('$financeBaseUrl/employee-salary-transactions/$targetEmpId$tokenParam');
      if (listRes.data == null || listRes.data['success'] != true) {
        return {'earnings': [], 'deductions': []};
      }

      final List list = listRes.data['data'] ?? [];
      final match = list.firstWhere(
        (it) => it['month']?.toString() == month.toString() && it['year']?.toString() == year.toString(),
        orElse: () => null,
      );

      if (match == null || match['master_id'] == null) {
        return {'earnings': [], 'deductions': []};
      }
      final masterId = match['master_id'];

      final transRes = await client.get('$financeBaseUrl/employee-salary-trans/$masterId$tokenParam');
      if (transRes.data == null || transRes.data['success'] != true) {
        return {'earnings': [], 'deductions': []};
      }

      final List transList = transRes.data['data'] ?? [];
      final List<Map<String, String>> earnings = [];
      final List<Map<String, String>> deductions = [];

      for (final t in transList) {
        final double amount = double.tryParse(t['amount']?.toString() ?? '0') ?? 0;
        if (amount > 0) {
          final String name = t['salary_head_name']?.toString() ?? t['salary_head']?['name']?.toString() ?? '';
          final String payHead = (t['pay_head']?.toString() ?? '').toLowerCase();
          final String amtFormatted = '₹${amount.toStringAsFixed(2)}';

          if (name.isNotEmpty && name.toLowerCase() != 'gross salary' && name.toLowerCase() != 'deductions') {
            if (payHead == 'deduction') {
              deductions.add({'name': name, 'amount': amtFormatted});
            } else {
              earnings.add({'name': name, 'amount': amtFormatted});
            }
          }
        }
      }
      return {'earnings': earnings, 'deductions': deductions};
    } catch (_) {
      return {'earnings': [], 'deductions': []};
    }
  }

  // ─── Error Handler ─────────────────────────────────────────────
  String _handleError(DioException e) {
    debugPrint('❌ [API Error] ${e.requestOptions.uri} (${e.response?.statusCode}): ${e.response?.data}');
    if (e.response != null) {
      final data = e.response!.data;
      String? rawMsg;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('error') && data['error'] != null) {
          rawMsg = data['error'].toString();
        } else if (data.containsKey('message') && data['message'] != null) {
          rawMsg = data['message'].toString();
        }
      } else if (data is String) {
        rawMsg = data;
      }

      final statusCode = e.response!.statusCode;

      if (rawMsg != null && rawMsg.trim().isNotEmpty) {
        if (rawMsg.contains('old_emp_code')) {
          return 'Invalid Employee Code or Password. (Server check failed for employee code).';
        }
        if (rawMsg.contains('Attempt to read property "MFT" on null') || rawMsg.contains('MFT')) {
          return 'Server configuration error: Attendance time range is missing or inactive in table daily_att on server. Please contact system administrator.';
        }
        final lower = rawMsg.toLowerCase();
        if (lower.contains('already applied')) {
          return 'Leave or Tour is already applied for these selected dates. Please choose different dates.';
        }
        if (lower.contains('leave not available') || lower.contains('not available')) {
          return 'Insufficient leave balance. You do not have enough days available for this leave type.';
        }
        if (lower.contains('past dates')) {
          return 'You cannot apply for leave for past dates as per policy.';
        }
        if (rawMsg.contains('<html') || rawMsg.contains('<!DOCTYPE') || rawMsg.contains('<body') || rawMsg.contains('<head')) {
          if (statusCode == 302) {
            return 'Application could not be saved. It appears leave/tour is already applied for these dates or balance is insufficient.';
          }
          return 'Server returned error ($statusCode). Please contact your system administrator.';
        }
        return rawMsg;
      }

      if (statusCode == 302) {
        return 'Leave or Tour is already applied for these selected dates or leave balance is insufficient.';
      }
      if (statusCode == 500) {
        return 'Internal server error occurred (500). Please contact your system administrator.';
      }
      return 'Server error ($statusCode). Please contact your system administrator.';
    } else if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Please check your internet connection.';
    } else if (e.type == DioExceptionType.connectionError) {
      return 'Unable to reach the server. Please verify your connection.';
    } else {
      return 'An unexpected issue occurred (${e.message ?? 'Unknown error'}).';
    }
  }
}