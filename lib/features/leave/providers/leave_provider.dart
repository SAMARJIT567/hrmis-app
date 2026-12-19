// ============================================================
// 📁 lib/features/leave/providers/leave_provider.dart
// ─────────────────────────────────────────────────────────────
// Leave request state management.
// ============================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../models/leave_model.dart';
import '../../../core/services/api_service.dart';

class LeaveProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<LeaveRequest> _all = [];
  List<LeaveRequest> _filtered = [];
  final List<CompOffCredit> _compOffReports = [];
  bool _isLoading = false;
  String _filter = 'All';
  String? _lastErrorMessage;

  List<LeavePolicy> _policies = [];
  List<String> _holidays = [];
  final Map<String, double> _serverDaysCache = {};

  List<LeaveRequest> get requests => _filtered;
  List<LeaveRequest> get allRequests => _all;
  List<CompOffCredit> get compOffReports => _compOffReports;
  bool get isLoading => _isLoading;
  String? get lastErrorMessage => _lastErrorMessage;
  String get currentFilter => _filter;
  List<LeavePolicy> get policies => _policies;
  List<String> get holidays => _holidays;
  Map<String, double> get serverDaysCache => _serverDaysCache;

  String getLeaveCacheKey(String fromDate, String toDate, String leaveType, bool isHalfDay) {
    final from = _cleanDateString(fromDate);
    final to = _cleanDateString(toDate);
    return '$from|$to|${leaveType.trim().toLowerCase()}|$isHalfDay';
  }

  static String _cleanDateString(String input) {
    final trimmed = input.trim();
    if (trimmed.contains(' ')) {
      return trimmed.split(' ').first;
    }
    return trimmed;
  }

  double? getServerDays(String fromDate, String toDate, String leaveType, bool isHalfDay) {
    if (isHalfDay) return 0.5;
    final key = getLeaveCacheKey(fromDate, toDate, leaveType, false);
    if (_serverDaysCache.containsKey(key)) return _serverDaysCache[key];

    for (var entry in _serverDaysCache.entries) {
      final parts = entry.key.split('|');
      if (parts.length >= 4) {
        if ((parts[0] == _cleanDateString(fromDate) || parts[0] == fromDate) &&
            (parts[1] == _cleanDateString(toDate) || parts[1] == toDate)) {
          return entry.value;
        }
      }
    }
    return null;
  }

  void cacheServerDays(String fromDate, String toDate, String leaveType, bool isHalfDay, double days) {
    final key = getLeaveCacheKey(fromDate, toDate, leaveType, isHalfDay);
    _serverDaysCache[key] = days;
  }

  Future<void> addCompOffReport(CompOffCredit report) async {
    _compOffReports.insert(0, report);
    notifyListeners();
    await _saveCompOffReports();
  }

  Future<void> approveCompOffReport(String id) async {
    final idx = _compOffReports.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _compOffReports[idx] = _compOffReports[idx].copyWith(status: 'approved');
      notifyListeners();
      await _saveCompOffReports();
    }
  }

  Future<void> rejectCompOffReport(String id) async {
    final idx = _compOffReports.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _compOffReports[idx] = _compOffReports[idx].copyWith(status: 'rejected');
      notifyListeners();
      await _saveCompOffReports();
    }
  }

  Future<void> updatePolicy(String id, int newTotal) async {
    final idx = _policies.indexWhere((p) => p.id == id);
    if (idx != -1) {
      _policies[idx] = _policies[idx].copyWith(totalDays: newTotal);
      _policies = List.from(_policies);
      notifyListeners();
      await _savePolicies();
    }
  }

  int get pendingCount {
    int leavePending = _all.where((r) => r.status == 'pending').length;
    int reportPending = _compOffReports.where((r) => r.status == 'pending').length;
    return leavePending + reportPending;
  }
  
  int get approvedCount => _all.where((r) => r.status == 'approved').length;
  int get rejectedCount => _all.where((r) => r.status == 'rejected').length;
  int get totalCount => _all.length + _compOffReports.length;

  LeaveProvider() {
    _clearOldLocalLeaveStorage().then((_) => loadLeaves());
  }

  Future<void> _clearOldLocalLeaveStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('leave_policies');
      await prefs.remove('leave_requests');
      await prefs.remove('compoff_reports');
      await prefs.remove('server_leave_days_cache');
    } catch (e) {
      debugPrint('Error clearing local leave storage: $e');
    }
  }

  Future<void> _savePolicies() async {
    // 100% Database Driven: No local storage saving
  }

  Future<void> _saveRequests() async {
    // 100% Database Driven: No local storage saving
  }

  Future<void> _saveCompOffReports() async {
    // 100% Database Driven: No local storage saving
  }

  Future<void> addLeaveRequest(LeaveRequest request) async {
    _all.insert(0, request);
    _applyFilter();
    notifyListeners();
    await _saveRequests();
  }

  Future<void> loadLeaves() async {
    _isLoading = true;
    _lastErrorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.getLeaves();
        
        // Parse holidays from response if provided
        if (response['holiday'] != null) {
          _holidays = List<String>.from(response['holiday'].map((e) => e.toString()));
        } else if (response['holidays'] != null) {
          _holidays = List<String>.from(response['holidays'].map((e) => e.toString()));
        }

        // Parse leave availability / policies dynamically from Laravel
        if (response['leave_availability'] != null) {
          final List<dynamic> availabilityList = response['leave_availability'];
          final parsedPolicies = availabilityList.map((item) {
            final leaveType = item['leave_type'];
            final id = item['leave_type_id']?.toString() ?? '';
            final title = leaveType?['name']?.toString() ?? id;
            final total = (item['available_count'] as num?)?.toInt() ?? 0;
            final used = (item['used_count'] as num?)?.toInt() ?? 0;

            final String description = 'Available Limit: $total days.';

            final isTour = (leaveType?['is_tour']?.toString().toLowerCase() == 'yes');
            final allowBackdate = (leaveType?['back_date_entry']?.toString().toLowerCase() == 'yes') ||
                                  (item['back_date_entry']?.toString().toLowerCase() == 'yes');
            final documentMandate = (leaveType?['document_mandate']?.toString().toLowerCase() == 'yes') ||
                                    (item['document_mandate']?.toString().toLowerCase() == 'yes');
            final isSandwich = (leaveType?['is_sandwich']?.toString().toLowerCase() == 'yes') ||
                               (item['is_sandwich']?.toString().toLowerCase() == 'yes');
            final minAllowed = int.tryParse(leaveType?['min_allowed']?.toString() ?? '') ?? 0;
            final maxAllowed = int.tryParse(leaveType?['max_allowed']?.toString() ?? '') ?? 0;
            final gender = leaveType?['gender']?.toString();
            final restrictedHoliday = (leaveType?['restricted_holiday']?.toString().toLowerCase() == 'yes');

            return LeavePolicy(
              id: id,
              title: title,
              description: description,
              totalDays: total,
              usedDays: used,
              iconName: isTour ? 'flight_takeoff_rounded' : 'event_note_rounded',
              colorValue: isTour ? 0xFF7C3AED : 0xFF1E40AF,
              allowBackdate: allowBackdate,
              documentMandate: documentMandate,
              isSandwich: isSandwich,
              minAllowed: minAllowed,
              maxAllowed: maxAllowed,
              isTour: isTour,
              gender: gender,
              restrictedHoliday: restrictedHoliday,
            );
          }).toList();

          if (parsedPolicies.isNotEmpty) {
            _policies = parsedPolicies;
          }
        }

        // Also merge or add leave types from response['leave_type'] (such as Tour)
        if (response['leave_type'] is List) {
          final List<LeavePolicy> updatedPolicies = List<LeavePolicy>.from(_policies);
          for (var lt in response['leave_type']) {
            if (lt is Map && lt['id'] != null) {
              final ltId = lt['id'].toString();
              final isTour = (lt['is_tour']?.toString().toLowerCase() == 'yes');
              final ltName = lt['name']?.toString() ?? (isTour ? 'Tour' : ltId);
              final allowBackdate = (lt['back_date_entry']?.toString().toLowerCase() == 'yes');
              final docMandate = (lt['document_mandate']?.toString().toLowerCase() == 'yes');
              final isSandwich = (lt['is_sandwich']?.toString().toLowerCase() == 'yes');
              final minAllowed = int.tryParse(lt['min_allowed']?.toString() ?? '') ?? 0;
              final maxAllowed = int.tryParse(lt['max_allowed']?.toString() ?? '') ?? 0;
              final gender = lt['gender']?.toString();
              final restrictedHoliday = (lt['restricted_holiday']?.toString().toLowerCase() == 'yes');

              final existingIndex = updatedPolicies.indexWhere((p) =>
                  p.id == ltId || p.title.toLowerCase() == ltName.toLowerCase());
              if (existingIndex != -1) {
                updatedPolicies[existingIndex] = updatedPolicies[existingIndex].copyWith(
                  allowBackdate: allowBackdate,
                  documentMandate: docMandate,
                  isSandwich: isSandwich,
                  minAllowed: minAllowed,
                  maxAllowed: maxAllowed,
                  isTour: isTour,
                  gender: gender,
                  restrictedHoliday: restrictedHoliday,
                );
              } else {
                updatedPolicies.add(
                  LeavePolicy(
                    id: ltId,
                    title: ltName,
                    description: 'Policy: $ltName',
                    totalDays: 0,
                    usedDays: 0,
                    iconName: isTour ? 'flight_takeoff_rounded' : 'event_note_rounded',
                    colorValue: isTour ? 0xFF7C3AED : 0xFF1E40AF,
                    allowBackdate: allowBackdate,
                    documentMandate: docMandate,
                    isSandwich: isSandwich,
                    minAllowed: minAllowed,
                    maxAllowed: maxAllowed,
                    isTour: isTour,
                    gender: gender,
                    restrictedHoliday: restrictedHoliday,
                  ),
                );
              }
            }
          }
          _policies = updatedPolicies;
        }

        // Parse requests/applications
        final List<dynamic>? myApps = response['my_applications'];
        final List<dynamic>? otherApps = response['other_employee_applications'];

        // Build dynamic leave type map from API
        final Map<String, String> leaveTypeMap = {};
        if (response['leave_type'] is List) {
          for (var lt in response['leave_type']) {
            if (lt is Map && lt['id'] != null && lt['name'] != null) {
              leaveTypeMap[lt['id'].toString()] = lt['name'].toString();
            }
          }
        }
        if (response['leave_availability'] is List) {
          for (var la in response['leave_availability']) {
            if (la is Map &&
                la['leave_type_id'] != null &&
                la['leave_type'] is Map &&
                la['leave_type']['name'] != null) {
              leaveTypeMap[la['leave_type_id'].toString()] = la['leave_type']['name'].toString();
            }
          }
        }

        // Determine logged-in user name & department from SharedPreferences or response['users']
        String currentUserName = 'Employee';
        String currentUserDept = '';
        final prefs = await SharedPreferences.getInstance();
        final userJson = prefs.getString('user_data');
        if (userJson != null) {
          try {
            final Map<String, dynamic> uMap = jsonDecode(userJson);
            if (uMap['name'] != null) currentUserName = uMap['name'].toString();
            if (uMap['department'] != null) currentUserDept = uMap['department'].toString();
          } catch (_) {}
        }
        if (response['users'] is List && (response['users'] as List).isNotEmpty) {
          final firstUser = (response['users'] as List).first;
          if (firstUser is Map && firstUser['name'] != null) {
            currentUserName = firstUser['name'].toString();
          }
        }

        final List<dynamic>? appsToProcess = myApps ?? otherApps;
        if (appsToProcess != null) {
          final rawReqs = appsToProcess
              .map((json) => LeaveRequest.fromJson(
                    json as Map<String, dynamic>,
                    leaveTypeMap: leaveTypeMap,
                    defaultEmployeeName: currentUserName,
                    defaultDepartment: currentUserDept,
                  ))
              .toList();

          final List<LeaveRequest> serverReqs = [];
          final List<LeaveRequest> toResolve = [];
          for (var req in rawReqs) {
            final isHalf = req.days == 0.5 ||
                           req.reason.toLowerCase().contains('half day') ||
                           req.reason.toLowerCase().contains('half-day');
            double reqDays = req.days;
            final cached = getServerDays(req.fromDate, req.toDate, req.leaveType, isHalf);
            if (cached != null && cached > 0) {
              reqDays = cached;
            } else if (reqDays <= 0) {
              // Check if previously present in _all with valid days (e.g. from optimistic apply)
              final existing = _all.firstWhere(
                (r) => r.fromDate == req.fromDate && r.toDate == req.toDate && r.leaveType == req.leaveType,
                orElse: () => req,
              );
              if (existing.days > 0) {
                reqDays = existing.days;
                cacheServerDays(req.fromDate, req.toDate, req.leaveType, isHalf, reqDays);
              }
            }

            final finalReq = (reqDays != req.days)
                ? LeaveRequest(
                    id: req.id,
                    employeeId: req.employeeId,
                    employeeName: req.employeeName,
                    department: req.department,
                    leaveType: req.leaveType,
                    fromDate: req.fromDate,
                    toDate: req.toDate,
                    days: reqDays > 0 ? reqDays : (isHalf ? 0.5 : 1.0),
                    reason: req.reason,
                    status: req.status,
                    appliedOn: req.appliedOn,
                    approvedBy: req.approvedBy,
                    remarks: req.remarks,
                    attachment: req.attachment,
                  )
                : req;

            serverReqs.add(finalReq);

            // Queue unresolved non-half-day requests for batched server calculation
            if (!isHalf && (cached == null || cached <= 0)) {
              toResolve.add(finalReq);
            }
          }

          _all = serverReqs;
          if (toResolve.isNotEmpty) {
            await Future.wait(
              toResolve.map((r) => resolveAndFetchServerDays(r, notify: false)),
            );
          }
          await _saveRequests();
        } else {
          _all = [];
          await _saveRequests();
        }
      } catch (e) {
        debugPrint('❌ Error loading leaves: $e');
        _lastErrorMessage = e.toString().replaceFirst('Exception: ', '');
        // Keep existing _all on network/parsing error to prevent blank screen
      }

    _applyFilter();
    _isLoading = false;
    notifyListeners();
  }

  void filterBy(String status) {
    _filter = status;
    _applyFilter();
  }

  void _applyFilter() {
    _filtered = _filter == 'All'
        ? List.from(_all)
        : _all.where((r) => r.status.toLowerCase() == _filter.toLowerCase()).toList();
    notifyListeners();
  }

  Future<void> approveLeave(String id) async {
    final idx = _all.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _all[idx] = LeaveRequest(
        id: _all[idx].id, employeeId: _all[idx].employeeId,
        employeeName: _all[idx].employeeName, department: _all[idx].department,
        leaveType: _all[idx].leaveType, fromDate: _all[idx].fromDate,
        toDate: _all[idx].toDate, days: _all[idx].days, reason: _all[idx].reason,
        status: 'approved', appliedOn: _all[idx].appliedOn, approvedBy: 'Admin',
      );
      _applyFilter();
      notifyListeners();
      await _saveRequests();
    }
  }

  Future<void> rejectLeave(String id) async {
    final idx = _all.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _all[idx] = LeaveRequest(
        id: _all[idx].id, employeeId: _all[idx].employeeId,
        employeeName: _all[idx].employeeName, department: _all[idx].department,
        leaveType: _all[idx].leaveType, fromDate: _all[idx].fromDate,
        toDate: _all[idx].toDate, days: _all[idx].days, reason: _all[idx].reason,
        status: 'rejected', appliedOn: _all[idx].appliedOn, approvedBy: 'Admin',
      );
      _applyFilter();
      notifyListeners();
      await _saveRequests();
    }
  }

  Future<bool> applyLeave({
    required String leaveType,
    required String fromDate,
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
    _isLoading = true;
    _lastErrorMessage = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('user_data');
      String employeeId = '';
      String currentUserName = 'Employee';
      String currentUserDept = '';
      //Tour or Leave Apply endpoint
      if (userJson != null) {
        final Map<String, dynamic> data = jsonDecode(userJson);
        employeeId = (data['user_id'] ?? data['id'])?.toString() ?? '';
        if (data['name'] != null) currentUserName = data['name'].toString();
        if (data['department'] != null) currentUserDept = data['department'].toString();
      }

      final response = await _apiService.applyLeave(
        employeeId: employeeId,
        leaveType: leaveType,
        formDate: fromDate,
        toDate: toDate,
        reason: reason,
        days: days,
        isHalfDay: isHalfDay,
        halfDayDate: halfDayDate,
        halfDayType: halfDayType,
        filePath: filePath,
        fileName: fileName,
        prefixFromDate: prefixFromDate,
        prefixToDate: prefixToDate,
        suffixFromDate: suffixFromDate,
        suffixToDate: suffixToDate,
        isLeavingHq: isLeavingHq,
        leavingLocation: leavingLocation,
        alternatePhoneNumber: alternatePhoneNumber,
        childName: childName,
        birthdate: birthdate,
        birthAttachmentPath: birthAttachmentPath,
        birthAttachmentName: birthAttachmentName,
        tourAdvance: tourAdvance,
        tourResponsibilityScope: tourResponsibilityScope,
        tourSecondaryZoneId: tourSecondaryZoneId,
        editableId: editableId,
      );

      final rawMsg = response['message']?.toString() ?? response['error']?.toString() ?? '';
      final status = response['status']?.toString().toLowerCase() ?? '';
      
      if (rawMsg.toLowerCase().contains('saved') || rawMsg.toLowerCase().contains('success') || status == 'success') {
        _lastErrorMessage = null;

        // Resolve leave title
        String resolvedTypeName = leaveType;
        final matchedPolicy = _policies.firstWhere(
          (p) => p.id == leaveType || p.title.toLowerCase() == leaveType.toLowerCase(),
          orElse: () => LeavePolicy(id: leaveType, title: leaveType == '14' ? 'Tour' : leaveType, description: '', totalDays: 0, usedDays: 0, iconName: '', colorValue: 0),
        );
        if (matchedPolicy.title.isNotEmpty) {
          resolvedTypeName = matchedPolicy.title;
        }

        final optimisticId = (editableId != null && editableId.isNotEmpty)
            ? editableId
            : (response['id'] ?? response['data']?['id'] ?? DateTime.now().millisecondsSinceEpoch).toString();
        final optimisticReq = LeaveRequest(
          id: optimisticId,
          employeeId: employeeId,
          employeeName: currentUserName,
          department: currentUserDept,
          leaveType: resolvedTypeName,
          fromDate: fromDate,
          toDate: toDate,
          days: days ?? 1.0,
          reason: reason,
          status: 'pending',
          appliedOn: DateFormat('dd-MM-yyyy').format(DateTime.now()),
          attachment: fileName ?? filePath?.split(RegExp(r'[\\/]')).last,
        );

        if (days != null && days > 0) {
          cacheServerDays(fromDate, toDate, leaveType, isHalfDay == 'yes', days);
          cacheServerDays(fromDate, toDate, resolvedTypeName, isHalfDay == 'yes', days);
        }

        _all.removeWhere((r) => r.fromDate == fromDate && r.toDate == toDate && r.leaveType == resolvedTypeName);
        _all.insert(0, optimisticReq);
        _applyFilter();
        notifyListeners();

        await loadLeaves(); // Reload to fetch the new leave record
        return true;
      }
      String cleanMsg = rawMsg;
      if (cleanMsg.contains('<html') || cleanMsg.contains('<!DOCTYPE') || cleanMsg.contains('<body') || cleanMsg.contains('<head')) {
        cleanMsg = 'A server or database issue occurred while processing your request. Please contact your system administrator.';
      }

      _lastErrorMessage = cleanMsg.isNotEmpty 
          ? cleanMsg 
          : 'Unable to submit leave request. Please check your leave balance or contact Administrator.';
      return false;
    } catch (e) {
      debugPrint('❌ Error applying leave to Laravel backend: $e');
      String err = e.toString().replaceFirst('Exception: ', '');
      if (err.contains('<html') || err.contains('<!DOCTYPE') || err.contains('<body') || err.contains('<head')) {
        err = 'A server or database issue occurred while processing your request. Please contact your system administrator.';
      }
      _lastErrorMessage = err;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<double?> calculateDaysViaApi({
    required String fromDate,
    required String toDate,
    required String leaveTypeId,
    bool isHalfDay = false,
  }) async {
    final result = await _apiService.calculateDaysFromApi(
      fromDate: fromDate,
      toDate: toDate,
      leaveTypeId: leaveTypeId,
      isHalfDay: isHalfDay,
    );
    if (result != null && result > 0) {
      cacheServerDays(fromDate, toDate, leaveTypeId, isHalfDay, result);
    }
    return result;
  }

  Future<void> resolveAndFetchServerDays(LeaveRequest req, {bool notify = true}) async {
    final isHalf = req.days == 0.5 ||
                   req.reason.toLowerCase().contains('half day') ||
                   req.reason.toLowerCase().contains('half-day');
    if (isHalf) return;

    final fromYmd = _formatToYmd(req.fromDate);
    final toYmd = _formatToYmd(req.toDate);
    if (fromYmd.isEmpty || toYmd.isEmpty) return;

    final cached = getServerDays(fromYmd, toYmd, req.leaveType, false);
    if (cached != null && cached > 0) return;

    String leaveTypeId = '1';
    final cleanType = req.leaveType.toLowerCase();
    if (cleanType.contains('tour') || req.leaveType == '14') {
      leaveTypeId = '14';
    } else if (cleanType.contains('casual') || cleanType == 'cl' || req.leaveType == '1') {
      leaveTypeId = '1';
    } else if (cleanType.contains('earned') || cleanType == 'el' || req.leaveType == '2') {
      leaveTypeId = '2';
    } else if (cleanType.contains('half pay') || cleanType == 'hpl' || req.leaveType == '3') {
      leaveTypeId = '3';
    } else if (cleanType.contains('commuted') || cleanType == 'col' || req.leaveType == '4') {
      leaveTypeId = '4';
    } else if (cleanType.contains('maternity') || req.leaveType == '9') {
      leaveTypeId = '9';
    } else if (cleanType.contains('child care') || req.leaveType == '11') {
      leaveTypeId = '11';
    } else if (cleanType.contains('matri pitri') || req.leaveType == '12') {
      leaveTypeId = '12';
    } else if (cleanType.contains('restricted') || req.leaveType == '13') {
      leaveTypeId = '13';
    } else {
      final p = _policies.firstWhere(
        (p) => p.title.toLowerCase() == cleanType || p.id == req.leaveType,
        orElse: () => const LeavePolicy(id: '1', title: '', description: '', totalDays: 0, usedDays: 0, iconName: '', colorValue: 0),
      );
      if (p.id.isNotEmpty && int.tryParse(p.id) != null) {
        leaveTypeId = p.id;
      }
    }

    try {
      final serverDays = await calculateDaysViaApi(
        fromDate: fromYmd,
        toDate: toYmd,
        leaveTypeId: leaveTypeId,
        isHalfDay: false,
      );

      if (serverDays != null && serverDays > 0) {
        cacheServerDays(fromYmd, toYmd, req.leaveType, false, serverDays);
        cacheServerDays(req.fromDate, req.toDate, req.leaveType, false, serverDays);
        cacheServerDays(fromYmd, toYmd, leaveTypeId, false, serverDays);

        final idx = _all.indexWhere((r) => r.id == req.id);
        if (idx != -1) {
          final existing = _all[idx];
          _all[idx] = LeaveRequest(
            id: existing.id,
            employeeId: existing.employeeId,
            employeeName: existing.employeeName,
            department: existing.department,
            leaveType: existing.leaveType,
            fromDate: existing.fromDate,
            toDate: existing.toDate,
            days: serverDays,
            reason: existing.reason,
            status: existing.status,
            appliedOn: existing.appliedOn,
            approvedBy: existing.approvedBy,
            remarks: existing.remarks,
            attachment: existing.attachment,
            prefixFromDate: existing.prefixFromDate,
            prefixToDate: existing.prefixToDate,
            suffixFromDate: existing.suffixFromDate,
            suffixToDate: existing.suffixToDate,
            isLeavingHq: existing.isLeavingHq,
            leavingLocation: existing.leavingLocation,
            alternatePhoneNumber: existing.alternatePhoneNumber,
            childName: existing.childName,
            childBirthDate: existing.childBirthDate,
            tourAdvance: existing.tourAdvance,
            tourResponsibilityScope: existing.tourResponsibilityScope,
            tourSecondaryZoneId: existing.tourSecondaryZoneId,
            halfDayOn: existing.halfDayOn,
            halfDayType: existing.halfDayType,
          );
          if (notify) {
            _applyFilter();
            notifyListeners();
          }
          await _saveRequests();
        }
      }
    } catch (_) {}
  }

  String _formatToYmd(String input) {
    try {
      final trimmed = input.trim();
      final dt = DateTime.tryParse(trimmed);
      if (dt != null) {
        return DateFormat('yyyy-MM-dd').format(dt);
      }
      if (trimmed.contains('-')) {
        final parts = trimmed.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) return trimmed;
          if (parts[2].length == 4) {
            return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
          }
        }
      }
      if (trimmed.contains('/')) {
        final parts = trimmed.split('/');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            return '${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}';
          }
          if (parts[2].length == 4) {
            return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
          }
        }
      }
    } catch (_) {}
    return input.trim();
  }
}
