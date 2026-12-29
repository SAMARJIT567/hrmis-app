// 📁 lib/features/auth/providers/auth_provider.dart

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/api_service.dart';

class AuthUser {
  final String id;
  final String name;
  final String email;
  final String role;
  final String department;
  final String designation;
  final String empCode;
  final String? avatarUrl;
  final String? gender;
  final int? survivingChildren;
  final bool isActive;
  final String? joiningDate;
  final String? employeeType;
  final String? zoneIds;
  final String? noZoneRequired;
  final String? registeredDeviceId;
  final String? deviceName;
  final String? attendanceFlag;
  final String? roster;

  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.department,
    this.designation = '',
    this.empCode = '',
    this.avatarUrl,
    this.gender,
    this.survivingChildren,
    this.isActive = true,
    this.joiningDate,
    this.employeeType,
    this.zoneIds,
    this.noZoneRequired,
    this.registeredDeviceId,
    this.deviceName,
    this.attendanceFlag,
    this.roster,
    this.rawData,
  });

  final Map<String, dynamic>? rawData;

  // Getters for Employee Details & Addresses directly from DB
  String? get mobileNumber => rawData?['mobile_number']?.toString();
  String? get alternateMobile => rawData?['alternate_mobile']?.toString();
  String? get dob => rawData?['dob']?.toString();
  String? get bloodGroup => rawData?['blood_group']?.toString();
  String? get guardianName => rawData?['guardian_name']?.toString() ?? rawData?['fathers_name']?.toString();
  String? get mothersName => rawData?['mothers_name']?.toString();
  String? get spouseName => rawData?['spouse_name']?.toString();
  String? get maritalStatus => rawData?['marital_status_id']?.toString();
  String? get nationality => rawData?['nationality']?.toString() ?? 'Indian';
  String? get religion => rawData?['religion_id']?.toString();
  String? get caste => rawData?['caste_id']?.toString();
  String? get personalFileNo => rawData?['personal_file_no']?.toString();
  String? get retirementDate => rawData?['date_of_retirement']?.toString();
  String? get bankAcNo =>
      rawData?['bank_ac_no']?.toString() ??
      rawData?['account_no']?.toString() ??
      rawData?['bank_account_no']?.toString() ??
      rawData?['bank_ac']?.toString();
  String? get bankIfscNo =>
      rawData?['bank_ifsc_no']?.toString() ??
      rawData?['ifsc_code']?.toString() ??
      rawData?['ifsc']?.toString() ??
      rawData?['bank_ifsc']?.toString();
  String? get bankName =>
      rawData?['bank_name']?.toString() ??
      rawData?['bank']?.toString();
  String? get panNo =>
      rawData?['pan_no']?.toString() ??
      rawData?['pan']?.toString() ??
      rawData?['pan_number']?.toString();
  String? get aadharNumber => rawData?['aadhar_number']?.toString();
  String? get pfNo => rawData?['pf_no']?.toString();
  String? get uanNo => rawData?['uan_no']?.toString();

  // Present Address getters
  String? get presentAddress1 => rawData?['present_address_1']?.toString() ??
      rawData?['present_address1']?.toString() ??
      rawData?['present_address']?.toString() ??
      rawData?['address_1']?.toString() ??
      rawData?['address1']?.toString();
  String? get presentAddress2 => rawData?['present_address_2']?.toString() ??
      rawData?['present_address2']?.toString() ??
      rawData?['address_2']?.toString();
  String? get presentLandmark => rawData?['present_address_landmark']?.toString() ??
      rawData?['present_landmark']?.toString() ??
      rawData?['landmark']?.toString();
  String? get presentPs => rawData?['present_ps']?.toString() ??
      rawData?['present_police_station']?.toString() ??
      rawData?['police_station']?.toString();
  String? get presentPo => rawData?['present_po']?.toString() ??
      rawData?['present_post_office']?.toString() ??
      rawData?['post_office']?.toString();
  String? get presentCity => rawData?['present_city']?.toString() ??
      rawData?['city']?.toString();
  String? get presentDistrict => rawData?['present_district']?.toString() ??
      rawData?['district']?.toString();
  String? get presentState => rawData?['present_state']?.toString() ??
      rawData?['state']?.toString();
  String? get presentPin => rawData?['present_pin']?.toString() ??
      rawData?['present_pin_code']?.toString() ??
      rawData?['present_pincode']?.toString() ??
      rawData?['pin']?.toString() ??
      rawData?['pincode']?.toString() ??
      rawData?['pin_code']?.toString();

  // Permanent Address getters
  String? get permanentAddress1 => rawData?['permanent_address_1']?.toString() ??
      rawData?['permanent_address1']?.toString() ??
      rawData?['permanent_address']?.toString();
  String? get permanentAddress2 => rawData?['permanent_address_2']?.toString() ??
      rawData?['permanent_address2']?.toString();
  String? get permanentAddress3 => rawData?['permanent_address_3']?.toString() ??
      rawData?['permanent_address3']?.toString();
  String? get permanentLandmark => rawData?['permanent_address_landmark']?.toString() ??
      rawData?['permanent_landmark']?.toString();
  String? get permanentPs => rawData?['permanent_ps']?.toString() ??
      rawData?['permanent_police_station']?.toString();
  String? get permanentPo => rawData?['permanent_po']?.toString() ??
      rawData?['permanent_post_office']?.toString();
  String? get permanentCity => rawData?['permanent_city']?.toString();
  String? get permanentDistrict => rawData?['permanent_district']?.toString();
  String? get permanentState => rawData?['permanent_state']?.toString();
  String? get permanentPin => rawData?['permanent_pin']?.toString() ??
      rawData?['permanent_pin_code']?.toString() ??
      rawData?['permanent_pincode']?.toString();

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    String resolvedRole = 'employee';
    if (json['role'] != null) {
      resolvedRole = json['role'].toString();
    } else {
      final roleIdsRaw = json['role_ids'];
      if (roleIdsRaw != null) {
        try {
          List<dynamic> parsedIds = [];
          if (roleIdsRaw is List) {
            parsedIds = roleIdsRaw;
          } else if (roleIdsRaw is String) {
            parsedIds = jsonDecode(roleIdsRaw) as List<dynamic>;
          }
          if (parsedIds.map((e) => e.toString()).contains('1')) {
            resolvedRole = 'admin';
          }
        } catch (e) {
          if (roleIdsRaw.toString().contains('"1"') || roleIdsRaw.toString().contains("'1'")) {
            resolvedRole = 'admin';
          }
        }
      }
    }

    String resolvedName = json['name']?.toString() ?? '';
    final rawEmpData = (json['raw_employee'] != null && json['raw_employee'] is Map)
        ? json['raw_employee'] as Map
        : (json['employee'] != null && json['employee'] is Map)
            ? json['employee'] as Map
            : json;
    final f = (rawEmpData['first_name'] ?? '').toString().trim();
    final m = (rawEmpData['middle_name'] ?? '').toString().trim();
    final l = (rawEmpData['last_name'] ?? '').toString().trim();
    final parts = [f, m, l].where((s) => s.isNotEmpty && s.toLowerCase() != 'null').toList();
    if (parts.isNotEmpty) {
      resolvedName = parts.join(' ');
    }

    final Map<String, dynamic> combinedRaw = {};
    if (json['raw_employee'] != null && json['raw_employee'] is Map) {
      combinedRaw.addAll(Map<String, dynamic>.from(json['raw_employee'] as Map));
    }
    if (json['employee'] != null && json['employee'] is Map) {
      combinedRaw.addAll(Map<String, dynamic>.from(json['employee'] as Map));
    }
    combinedRaw.addAll(json);

    return AuthUser(
      id: (json['user_id'] ?? json['id'])?.toString() ?? '',
      name: resolvedName,
      email: json['email'] ?? '',
      role: resolvedRole,
      department: json['department'] ?? '',
      designation: json['designation'] ?? '',
      empCode: json['emp_code'] ?? '',
      avatarUrl: json['avatar_url'] ?? json['profile_path'],
      gender: json['gender'],
      survivingChildren: json['surviving_children'],
      isActive: json['is_active'] == 1 || json['is_active'] == true || json['is_active'] == '1',
      joiningDate: json['joining_date'],
      employeeType: json['employee_type'] ?? json['appointment_type'],
      zoneIds: json['zone_ids']?.toString(),
      noZoneRequired: json['no_zone_required']?.toString(),
      registeredDeviceId: json['registered_device_id']?.toString(),
      deviceName: json['device_name']?.toString(),
      attendanceFlag: json['attendance_flag']?.toString(),
      roster: json['roster']?.toString(),
      rawData: combinedRaw,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'department': department,
    'designation': designation,
    'emp_code': empCode,
    'avatar_url': avatarUrl,
    'gender': gender,
    'surviving_children': survivingChildren,
    'is_active': isActive,
    'joining_date': joiningDate,
    'employee_type': employeeType,
    'zone_ids': zoneIds,
    'no_zone_required': noZoneRequired,
    'registered_device_id': registeredDeviceId,
    'device_name': deviceName,
    'attendance_flag': attendanceFlag,
    'roster': roster,
    'raw_employee': rawData,
  };
}

class AuthProvider extends ChangeNotifier {
  AuthUser? _currentUser;
  bool _isLoading = false;
  bool _isLoggedIn = false;
  String? _errorMessage;
  String? _token;
  Map<String, dynamic>? _latestAddressRequest;
  List<Map<String, dynamic>> _addressChangeRequests = [];
  Map<String, dynamic>? _correspondenceAddress;

  final ApiService _apiService = ApiService();
  late final Future<void> _sessionInitFuture;

  AuthUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  String? get errorMessage => _errorMessage;
  String? get token => _token;
  Map<String, dynamic>? get latestAddressRequest => _latestAddressRequest;
  List<Map<String, dynamic>> get addressChangeRequests => _addressChangeRequests;
  Map<String, dynamic>? get correspondenceAddress => _correspondenceAddress;
  bool get isAdmin => _currentUser?.role == 'admin';
  bool get isEmployee => _currentUser?.role == 'employee';

  AuthProvider() {
    _initApi();
    _sessionInitFuture = _checkSession();
  }

  /// Resolves once the initial local session restore from storage completes.
  Future<void> ensureSessionLoaded() => _sessionInitFuture;

  void _initApi() {
    _apiService.init();
    ApiService.onUnauthorized = () {
      _clearSession();
    };
  }

  Timer? _deviceCheckTimer;

  void _startDeviceCheckTimer() {
    _deviceCheckTimer?.cancel();
    // Periodically sync profile from backend every 5 minutes if logged in
    _deviceCheckTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (_isLoggedIn && !isAdmin) {
        fetchProfile(silent: true);
      }
    });
  }

  void _stopDeviceCheckTimer() {
    _deviceCheckTimer?.cancel();
    _deviceCheckTimer = null;
  }

  Future<void> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final userJson = prefs.getString('user_data');

    if (token != null && token.isNotEmpty && userJson != null) {
      try {
        _token = token;
        final Map<String, dynamic> data = jsonDecode(userJson) as Map<String, dynamic>;
        _currentUser = AuthUser.fromJson(data);
        _isLoggedIn = true;
        fetchProfile(silent: true);
        _startDeviceCheckTimer();
        notifyListeners();
      } catch (e) {
        // Invalid stored data
        await _clearSession();
      }
    }
  }

  Future<void> _clearSession() async {
    _stopDeviceCheckTimer();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_data');
    await prefs.remove('user_email');
    _token = null;
    _currentUser = null;
    _latestAddressRequest = null;
    _addressChangeRequests = [];
    _correspondenceAddress = null;
    _isLoggedIn = false;
    notifyListeners();
  }

  // ─── LOGIN ──────────────────────────────────────────────────────
  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.login(
        email: email.trim(),
        password: password,
      );

      final token = response['token'] as String?;
      final userData = response['user'] as Map<String, dynamic>?;
      final empData = response['employee'] as Map<String, dynamic>?;

      if (token == null || userData == null) {
        _errorMessage = 'Invalid server response';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final Map<String, dynamic> combinedUserData = Map<String, dynamic>.from(userData);
      if (empData != null) {
        combinedUserData.addAll(empData);
        combinedUserData['raw_employee'] = empData;
        if (empData['user_id'] != null) {
          combinedUserData['user_id'] = empData['user_id'];
          combinedUserData['id'] = empData['user_id'];
        } else if (userData['id'] != null) {
          combinedUserData['user_id'] = userData['id'];
          combinedUserData['id'] = userData['id'];
        }
      }

      _token = token;
      _currentUser = AuthUser.fromJson(combinedUserData);
      _isLoggedIn = true;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('jwt_token', token);
      await prefs.setString('user_data', jsonEncode(combinedUserData));
      if (rememberMe) {
        await prefs.setString('user_email', email);
      }

      _isLoading = false;
      _errorMessage = null;
      fetchProfile(silent: true);
      _startDeviceCheckTimer();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ─── LOGOUT ─────────────────────────────────────────────────────
  Future<void> logout() async {
    try {
      // Optional: Call logout API
      // await _apiService.logout();
    } catch (e) {
      // Ignore errors on logout
    } finally {
      ApiService.clearFinanceSession();
      ApiService.clearTourContextCache();
      await _clearSession();
    }
  }

  // ─── Update Profile ───────────────────────────────────────────
  Future<void> updateCurrentUser({
    required String name,
    required String email,
    required String department,
    required String designation,
  }) async {
    if (_currentUser == null) return;

    // Update local
    _currentUser = AuthUser(
      id: _currentUser!.id,
      name: name,
      email: email,
      role: _currentUser!.role,
      department: department,
      designation: designation,
      empCode: _currentUser!.empCode,
      isActive: _currentUser!.isActive,
    );

    // Save to storage
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(_currentUser!.toJson()));
    await prefs.setString('user_name_${_currentUser!.id}', name);
    await prefs.setString('user_email_${_currentUser!.id}', email);
    await prefs.setString('user_department_${_currentUser!.id}', department);
    await prefs.setString('user_designation_${_currentUser!.id}', designation);

    notifyListeners();
  }

  Future<void> updateProfileImage(String base64Image) async {
    if (_currentUser == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_image_${_currentUser!.id}', base64Image);
    notifyListeners();
  }

  Future<String?> getProfileImage() async {
    if (_currentUser == null) return null;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('profile_image_${_currentUser!.id}');
  }

  Future<void> fetchAddressChangeRequests() async {
    if (_currentUser == null) return;
    try {
      final response = await _apiService.getAddressChangeRequests();
      final latest = response['latest_request'];
      if (latest is Map) {
        _latestAddressRequest = Map<String, dynamic>.from(latest);
      } else {
        _latestAddressRequest = null;
      }

      final corr = response['correspondence_address'];
      if (corr is Map) {
        _correspondenceAddress = Map<String, dynamic>.from(corr);
      }

      final list = response['requests'];
      if (list is List) {
        _addressChangeRequests = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('⚠️ Failed to fetch address change requests: $e');
    }
  }

  Future<String?> submitAddressChangeRequest(Map<String, dynamic> payload) async {
    if (_currentUser == null) return null;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.submitAddressChangeRequest(payload);
      final data = response['data'];
      if (data is Map) {
        _latestAddressRequest = Map<String, dynamic>.from(data);
      }
      await fetchAddressChangeRequests();
      _isLoading = false;
      notifyListeners();
      return response['message']?.toString() ??
          'Your address change request has been submitted to the P&A Department for approval.';
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> fetchProfile({bool silent = false}) async {
    if (_currentUser == null) return;
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }
    try {
      final response = await _apiService.getProfile();
      final dataBlock = response['data'];
      if (dataBlock is Map) {
        final latestReq = dataBlock['latest_address_request'];
        _latestAddressRequest = latestReq is Map ? Map<String, dynamic>.from(latestReq) : null;
        final corrAddr = dataBlock['correspondence_address'];
        _correspondenceAddress = corrAddr is Map ? Map<String, dynamic>.from(corrAddr) : null;
      }
      final userData = response['user'] ?? response['data']?['user'] ?? response['data'];
      final empData = response['employee'] ?? response['data']?['employee'] ?? (userData is Map ? userData['employee'] : null);
      final addressData = response['address'] ?? response['addresses'] ?? response['data']?['address'] ?? response['data']?['addresses'];

      if (userData != null && userData is Map) {
        final Map<String, dynamic> merged = Map<String, dynamic>.from(userData);
        if (empData != null && empData is Map) {
          final empMap = Map<String, dynamic>.from(empData);
          merged.addAll(empMap);
          if (empMap['user_id'] != null) {
            merged['user_id'] = empMap['user_id'];
            merged['id'] = empMap['user_id'];
          } else if (userData['id'] != null) {
            merged['user_id'] = userData['id'];
            merged['id'] = userData['id'];
          }
          merged['gender'] = empMap['gender'];
          merged['emp_code'] = empMap['code'] ?? userData['emp_code'];
          merged['mobile_number'] = empMap['mobile_number'];
          merged['surviving_children'] = empMap['surviving_children'];
          merged['joining_date'] = empMap['date_of_joining'] ?? empMap['datetime_of_joining'];
          merged['employee_type'] = empMap['appointment_type'];
          
          if (empMap['profile_path'] != null && empMap['profile_path'].toString().trim().isNotEmpty) {
            final path = empMap['profile_path'].toString().trim();
            final origin = _apiService.baseUrl.replaceAll(RegExp(r'/api/?$'), '').replaceAll(RegExp(r'/+$'), '');
            final cleanPath = path.replaceAll(RegExp(r'^/+'), '');
            merged['avatar_url'] = path.startsWith('http') ? path : '$origin/$cleanPath';
          }

          final fName = (empMap['first_name'] ?? '').toString().trim();
          final mName = (empMap['middle_name'] ?? '').toString().trim();
          final lName = (empMap['last_name'] ?? '').toString().trim();
          final fullNameParts = [fName, mName, lName]
              .where((s) => s.isNotEmpty && s.toLowerCase() != 'null')
              .toList();
          if (fullNameParts.isNotEmpty) {
            merged['name'] = fullNameParts.join(' ');
          }

          String? deptName;
          if (empMap['department'] != null) {
            deptName = empMap['department'] is Map
                ? empMap['department']['name']?.toString()
                : empMap['department'].toString();
          }
          String? desigName;
          if (empMap['designation'] != null) {
            desigName = empMap['designation'] is Map
                ? empMap['designation']['name']?.toString()
                : empMap['designation'].toString();
          }

          final deptId = empMap['department_id']?.toString();
          final desigId = empMap['designation_id']?.toString();

          if ((deptName == null || deptName.isEmpty || int.tryParse(deptName) != null) ||
              (desigName == null || desigName.isEmpty || int.tryParse(desigName) != null)) {
            try {
              final masterData = await _apiService.getMasterData();
              final departments = masterData['department'] as List<dynamic>?;
              final designations = masterData['designation'] as List<dynamic>?;

              if (deptId != null && departments != null) {
                final match = departments.firstWhere(
                  (d) => d['id']?.toString() == deptId,
                  orElse: () => null,
                );
                if (match != null && match['name'] != null) {
                  deptName = match['name'].toString();
                }
              }

              if (desigId != null && designations != null) {
                final match = designations.firstWhere(
                  (d) => d['id']?.toString() == desigId,
                  orElse: () => null,
                );
                if (match != null && match['name'] != null) {
                  desigName = match['name'].toString();
                }
              }
            } catch (e) {
              debugPrint('⚠️ Could not fetch master data for profile: $e');
            }
          }

          if (deptName != null && deptName.isNotEmpty) {
            merged['department'] = deptName;
          }
          if (desigName != null && desigName.isNotEmpty) {
            merged['designation'] = desigName;
          }

          // Also check relations inside employee for addresses
          final empAddresses = empMap['addresses'] ?? empMap['address'];
          if (empAddresses != null) {
            if (empAddresses is Map) {
              merged.addAll(Map<String, dynamic>.from(empAddresses));
            } else if (empAddresses is List) {
              for (final addr in empAddresses) {
                if (addr is Map) {
                  final type = addr['type']?.toString().toLowerCase() ?? addr['address_type']?.toString().toLowerCase();
                  if (type == 'present' || type == '1' || type == 'current') {
                    merged['present_address_1'] = addr['address_1'] ?? addr['address1'] ?? addr['address'];
                    merged['present_address_2'] = addr['address_2'] ?? addr['address2'];
                    merged['present_city'] = addr['city'];
                    merged['present_district'] = addr['district'];
                    merged['present_state'] = addr['state'];
                    merged['present_pin'] = addr['pin'] ?? addr['pincode'] ?? addr['pin_code'] ?? addr['zip'];
                    merged['present_ps'] = addr['police_station'] ?? addr['ps'];
                    merged['present_po'] = addr['post_office'] ?? addr['po'];
                    merged['present_landmark'] = addr['landmark'];
                  } else if (type == 'permanent' || type == '2') {
                    merged['permanent_address_1'] = addr['address_1'] ?? addr['address1'] ?? addr['address'];
                    merged['permanent_address_2'] = addr['address_2'] ?? addr['address2'];
                    merged['permanent_address_3'] = addr['address_3'] ?? addr['address3'];
                    merged['permanent_city'] = addr['city'];
                    merged['permanent_district'] = addr['district'];
                    merged['permanent_state'] = addr['state'];
                    merged['permanent_pin'] = addr['pin'] ?? addr['pincode'] ?? addr['pin_code'] ?? addr['zip'];
                    merged['permanent_ps'] = addr['police_station'] ?? addr['ps'];
                    merged['permanent_po'] = addr['post_office'] ?? addr['po'];
                    merged['permanent_landmark'] = addr['landmark'];
                  }
                }
              }
            }
          }

          merged['raw_employee'] = empMap;
        }

        // Check top-level address relations
        if (addressData != null) {
          if (addressData is Map) {
            merged.addAll(Map<String, dynamic>.from(addressData));
          } else if (addressData is List) {
            for (final addr in addressData) {
              if (addr is Map) {
                final type = addr['type']?.toString().toLowerCase() ?? addr['address_type']?.toString().toLowerCase();
                if (type == 'present' || type == '1' || type == 'current') {
                  merged['present_address_1'] = addr['address_1'] ?? addr['address1'] ?? addr['address'];
                  merged['present_address_2'] = addr['address_2'] ?? addr['address2'];
                  merged['present_city'] = addr['city'];
                  merged['present_district'] = addr['district'];
                  merged['present_state'] = addr['state'];
                  merged['present_pin'] = addr['pin'] ?? addr['pincode'] ?? addr['pin_code'] ?? addr['zip'];
                  merged['present_ps'] = addr['police_station'] ?? addr['ps'];
                  merged['present_po'] = addr['post_office'] ?? addr['po'];
                  merged['present_landmark'] = addr['landmark'];
                } else if (type == 'permanent' || type == '2') {
                  merged['permanent_address_1'] = addr['address_1'] ?? addr['address1'] ?? addr['address'];
                  merged['permanent_address_2'] = addr['address_2'] ?? addr['address2'];
                  merged['permanent_address_3'] = addr['address_3'] ?? addr['address3'];
                  merged['permanent_city'] = addr['city'];
                  merged['permanent_district'] = addr['district'];
                  merged['permanent_state'] = addr['state'];
                  merged['permanent_pin'] = addr['pin'] ?? addr['pincode'] ?? addr['pin_code'] ?? addr['zip'];
                  merged['permanent_ps'] = addr['police_station'] ?? addr['ps'];
                  merged['permanent_po'] = addr['post_office'] ?? addr['po'];
                  merged['permanent_landmark'] = addr['landmark'];
                }
              }
            }
          }
        }

        // Also sync leave-specific assignment settings (roster, no_zone_required, zone_ids)
        try {
          final leaveUser = await _apiService.getLeaveUser();
          if (leaveUser != null) {
            if (leaveUser['roster'] != null) {
              merged['roster'] = leaveUser['roster'].toString();
            }
            if (leaveUser['no_zone_required'] != null) {
              merged['no_zone_required'] = leaveUser['no_zone_required'].toString();
            }
            if (leaveUser['zone_ids'] != null) {
              merged['zone_ids'] = leaveUser['zone_ids'].toString();
            }
            if (leaveUser['attendance_flag'] != null) {
              merged['attendance_flag'] = leaveUser['attendance_flag'].toString();
            }
          }
        } catch (e) {
          debugPrint('⚠️ Could not sync leave user profile: $e');
        }
        
        _currentUser = AuthUser.fromJson(merged);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', jsonEncode(merged));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('❌ Error fetching profile from backend: $e');
    } finally {
      if (!silent) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopDeviceCheckTimer();
    super.dispose();
  }
}