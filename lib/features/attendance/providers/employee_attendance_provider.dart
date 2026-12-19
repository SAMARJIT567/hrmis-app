// ============================================================
// 📁 lib/features/attendance/providers/employee_attendance_provider.dart
// ============================================================
// Provider for managing individual employee attendance state
// ============================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/services/api_service.dart';

class EmployeeAttendanceRecord {
  final String id;
  final String date;
  final String? checkIn;
  final String? checkOut;
  final String status;
  final String? workHours;
  final String? lateDuration;
  final String? leaveType;
  final String? checkInSelfie;
  final double? latitude;
  final double? longitude;

  const EmployeeAttendanceRecord({
    required this.id,
    required this.date,
    this.checkIn,
    this.checkOut,
    required this.status,
    this.workHours,
    this.lateDuration,
    this.leaveType,
    this.checkInSelfie,
    this.latitude,
    this.longitude,
  });
}

class EmployeeAttendanceProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<EmployeeAttendanceRecord> _records = [];
  bool _isLoading = false;
  bool _isCheckedIn = false;
  String? _currentCheckInTime;
  String? _currentLateDuration;

  List<String> _holidays = [];
  String _weekend = 'Sunday';

  // Isolated state for AttendanceCalendarScreen so month navigation
  // never overwrites global dashboard/check-in _records.
  List<EmployeeAttendanceRecord> _calendarRecords = [];
  List<String> _calendarHolidays = [];
  String _calendarWeekend = 'Sunday';
  Map<String, dynamic>? _calendarRoster;
  bool _isCalendarLoading = false;
  String? _calendarError;
  int _calendarRequestSeq = 0;

  List<EmployeeAttendanceRecord> get records => _records;
  List<String> get holidays => _holidays;
  String get weekend => _weekend;
  bool get isLoading => _isLoading;
  bool get isCheckedIn => _isCheckedIn;
  String? get currentCheckInTime => _currentCheckInTime;
  String? get currentLateDuration => _currentLateDuration;

  List<EmployeeAttendanceRecord> get calendarRecords => _calendarRecords;
  List<String> get calendarHolidays => _calendarHolidays;
  String get calendarWeekend => _calendarWeekend;
  Map<String, dynamic>? get calendarRoster => _calendarRoster;
  bool get isCalendarLoading => _isCalendarLoading;
  String? get calendarError => _calendarError;

  /// Parses date strings in yyyy-MM-dd, dd MMM yyyy, dd-MM-yyyy, or ISO-8601.
  static DateTime? parseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.contains(RegExp(r'[a-zA-Z]'))) {
      try {
        return DateFormat('dd MMM yyyy').parseStrict(trimmed);
      } catch (_) {}
    }

    final dateOnly = trimmed.split(' ').first.split('T').first;
    if (dateOnly.contains('-')) {
      final parts = dateOnly.split('-');
      if (parts.length == 3) {
        final p0 = int.tryParse(parts[0]);
        final p1 = int.tryParse(parts[1]);
        final p2 = int.tryParse(parts[2]);
        if (p0 != null && p1 != null && p2 != null) {
          if (parts[0].length == 4) return DateTime(p0, p1, p2);
          if (parts[2].length == 4) return DateTime(p2, p1, p0);
        }
      }
    }

    return DateTime.tryParse(trimmed);
  }

  /// Returns true when [date] is a week-off according to backend [_calendarRoster]
  /// (any weekday key whose value is null), backend [_calendarWeekend], or 2nd/4th Saturday.
  bool isWeekendDay(DateTime date) {
    final dayKey = DateFormat('EEEE').format(date).toLowerCase();
    if (_calendarRoster != null && _calendarRoster![dayKey] == null) {
      return true;
    }
    if (dayKey == _calendarWeekend.toLowerCase()) {
      return true;
    }
    if (date.weekday == DateTime.saturday) {
      final weekOfMonth = (date.day / 7).ceil();
      if (weekOfMonth == 2 || weekOfMonth == 4) {
        return true;
      }
    }
    return false;
  }

  static const Map<String, String> _statusMap = {
    'holiday': 'Holiday',
    'weekend': 'Weekend',
    'on_tour': 'Tour',
    'tour': 'Tour',
    'by_admin': 'Present',
    'present': 'Present',
    'not_in_time': 'Present',
    'late': 'Present',
    'late_in': 'Present',
    'early_out': 'Early Out',
    'half_day': 'Half Day',
    'halfday': 'Half Day',
    'on_leave': 'Leave',
    'leave': 'Leave',
    'absent': 'Absent',
  };

  static String _mapAttendanceStatus(String? rawStatus) {
    final trimmed = rawStatus?.trim() ?? '';
    if (trimmed.isEmpty) return 'Present';
    return _statusMap[trimmed.toLowerCase()] ?? trimmed;
  }

  bool _isSameDay(String dateStr, DateTime target) {
    final parsed = parseDate(dateStr);
    if (parsed != null) {
      return parsed.year == target.year &&
          parsed.month == target.month &&
          parsed.day == target.day;
    }
    final ymd = DateFormat('yyyy-MM-dd').format(target);
    final dmy = DateFormat('dd MMM yyyy').format(target);
    return dateStr == ymd || dateStr == dmy;
  }

  EmployeeAttendanceRecord? get todayRecord {
    final now = DateTime.now();
    for (final r in _records) {
      if (_isSameDay(r.date, now)) {
        return r;
      }
    }
    return null;
  }

  bool get hasCheckedIn => todayRecord?.checkIn != null;
  bool get hasCheckedOut => todayRecord?.checkOut != null;
  bool get isCompletedToday => hasCheckedIn && hasCheckedOut;

  int get presentCount {
    final now = DateTime.now();
    final Set<String> uniquePresentDates = {};
    for (final r in _records) {
      try {
        DateTime recordDate;
        if (r.date.contains(RegExp(r'[a-zA-Z]'))) {
          recordDate = DateFormat('dd MMM yyyy').parse(r.date);
        } else {
          recordDate = DateFormat('yyyy-MM-dd').parse(r.date);
        }
        if (recordDate.month == now.month && recordDate.year == now.year) {
          final s = r.status.toLowerCase().trim();
          if (s == 'present' || s == 'late' || s == 'late in' || s == 'half day' || s == 'tour' || s == 'early out') {
            uniquePresentDates.add(DateFormat('yyyy-MM-dd').format(recordDate));
          }
        }
      } catch (_) {}
    }
    return uniquePresentDates.length;
  }

  int get absentCount {
    if (_records.isEmpty) return 0;
    
    DateTime? refDate;
    for (final r in _records) {
      try {
        if (r.date.contains(RegExp(r'[a-zA-Z]'))) {
          refDate = DateFormat('dd MMM yyyy').parse(r.date);
        } else {
          refDate = DateFormat('yyyy-MM-dd').parse(r.date);
        }
        break;
      } catch (_) {}
    }
    
    if (refDate == null) return 0;
    
    final year = refDate.year;
    final month = refDate.month;
    final now = DateTime.now();
    final bool isCurrentMonth = (now.month == month && now.year == year);
    
    final int endDay = isCurrentMonth ? now.day - 1 : DateTime(year, month + 1, 0).day;
    int workingDays = 0;
    
    for (int d = 1; d <= endDay; d++) {
      final date = DateTime(year, month, d);
      final dayOfWeek = DateFormat('EEEE').format(date);
      final isWeekend = dayOfWeek.toLowerCase() == weekend.toLowerCase();
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final isHoliday = holidays.contains(dateStr);
      
      if (!isWeekend && !isHoliday) {
        workingDays++;
      }
    }
    
    final Set<String> uniqueAttendedDates = {};
    for (final r in _records) {
      try {
        DateTime recordDate;
        if (r.date.contains(RegExp(r'[a-zA-Z]'))) {
          recordDate = DateFormat('dd MMM yyyy').parse(r.date);
        } else {
          recordDate = DateFormat('yyyy-MM-dd').parse(r.date);
        }
        if (recordDate.month == month && recordDate.year == year && recordDate.day <= endDay) {
          final s = r.status.toLowerCase().trim();
          if (s == 'present' || s == 'late' || s == 'late in' || s == 'half day' || s == 'tour' || s == 'early out' || s == 'leave' || s == 'on_leave') {
            uniqueAttendedDates.add(DateFormat('yyyy-MM-dd').format(recordDate));
          }
        }
      } catch (_) {}
    }

    final attendedDays = uniqueAttendedDates.length;
    final calculatedAbsent = workingDays - attendedDays;
    return calculatedAbsent > 0 ? calculatedAbsent : 0;
  }

  int get lateCount {
    final now = DateTime.now();
    final Set<String> uniqueLateDates = {};
    for (final r in _records) {
      try {
        DateTime recordDate;
        if (r.date.contains(RegExp(r'[a-zA-Z]'))) {
          recordDate = DateFormat('dd MMM yyyy').parse(r.date);
        } else {
          recordDate = DateFormat('yyyy-MM-dd').parse(r.date);
        }
        if (recordDate.month == now.month && recordDate.year == now.year) {
          final s = r.status.toLowerCase().trim();
          if (s == 'late' || s == 'late in') {
            uniqueLateDates.add(DateFormat('yyyy-MM-dd').format(recordDate));
          }
        }
      } catch (_) {}
    }
    return uniqueLateDates.length;
  }

  EmployeeAttendanceProvider() {
    loadMyAttendance();
  }

  List<EmployeeAttendanceRecord> _parseAttendenceList(List<dynamic> list) {
    final parsed = list.map((json) {
      final displayStatus = _mapAttendanceStatus(json['status']?.toString());

      String? workHours;
      final wh = json['working_hour']?.toString();
      if (wh != null && wh.length >= 5) {
        try {
          final h = int.parse(wh.substring(0, 2));
          final m = int.parse(wh.substring(3, 5));
          workHours = '${h}h ${m}m';
        } catch (_) {}
      }

      String? checkIn;
      String? checkOut;
      if (json['in_time'] != null) {
        try {
          final dt = DateTime.parse(json['in_time'].toString());
          checkIn = DateFormat('hh:mm a').format(dt);
        } catch (_) {
          checkIn = json['in_time'].toString();
        }
      }
      if (json['out_time'] != null) {
        try {
          final dt = DateTime.parse(json['out_time'].toString());
          checkOut = DateFormat('hh:mm a').format(dt);
        } catch (_) {
          checkOut = json['out_time'].toString();
        }
      }

      final leaveTypeStr = json['leave_type']?['name']?.toString();

      return EmployeeAttendanceRecord(
        id: json['id']?.toString() ?? '',
        date: json['punch_date']?.toString() ?? '',
        checkIn: checkIn,
        checkOut: checkOut,
        status: displayStatus,
        workHours: workHours,
        lateDuration: null,
        leaveType: leaveTypeStr,
        checkInSelfie: json['check_in_selfie']?.toString(),
        latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
        longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
      );
    }).toList();

    parsed.sort((a, b) {
      final da = parseDate(a.date);
      final db = parseDate(b.date);
      if (da == null || db == null) return 0;
      return db.compareTo(da);
    });
    return parsed;
  }

  List<EmployeeAttendanceRecord> _parseAdminDataList(List<dynamic> data) {
    return data.map((json) {
      return EmployeeAttendanceRecord(
        id: json['id']?.toString() ?? '',
        date: json['date']?.toString() ?? '',
        checkIn: json['check_in']?.toString(),
        checkOut: json['check_out']?.toString(),
        status: _mapAttendanceStatus(json['status']?.toString()),
        workHours: json['work_hours']?.toString(),
        lateDuration: null,
      );
    }).toList();
  }

  Future<void> loadMyAttendance({String? month, String? year}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.getAttendance(month: month, year: year);

      if (response['attendence'] != null) {
        _records = _parseAttendenceList(response['attendence'] as List<dynamic>);
        _holidays = response['holiday'] != null
            ? List<String>.from((response['holiday'] as List).map((item) => item.toString()))
            : [];
        _weekend = response['weekend']?.toString() ?? 'Sunday';
      } else if (response['status'] == 'success' && response['data'] != null) {
        _records = _parseAdminDataList(response['data'] as List<dynamic>);
        _holidays = [];
        _weekend = 'Sunday';
      } else {
        _records = [];
        _holidays = [];
        _weekend = 'Sunday';
      }
    } catch (e) {
      debugPrint('❌ Error loading attendance: $e');
      _records = [];
      _holidays = [];
      _weekend = 'Sunday';
    }

    _checkTodayAttendance();
    _isLoading = false;
    notifyListeners();
  }

  /// Loads attendance, holidays, weekend, and roster for [AttendanceCalendarScreen]
  /// without mutating global [_records] or dashboard/check-in state.
  Future<void> loadCalendarAttendance({required String month, required String year}) async {
    final int seq = ++_calendarRequestSeq;
    _isCalendarLoading = true;
    _calendarError = null;
    notifyListeners();

    try {
      final response = await _apiService.getAttendance(month: month, year: year);
      if (seq != _calendarRequestSeq) return;

      if (response['attendence'] != null) {
        _calendarRecords = _parseAttendenceList(response['attendence'] as List<dynamic>);
        _calendarHolidays = response['holiday'] != null
            ? List<String>.from((response['holiday'] as List).map((item) => item.toString()))
            : [];
        _calendarWeekend = response['weekend']?.toString() ?? 'Sunday';
        _calendarRoster = response['roster'] is Map<String, dynamic>
            ? Map<String, dynamic>.from(response['roster'] as Map)
            : (response['roster'] is Map
                ? Map<String, dynamic>.from(response['roster'] as Map)
                : null);
      } else if (response['status'] == 'success' && response['data'] != null) {
        _calendarRecords = _parseAdminDataList(response['data'] as List<dynamic>);
        _calendarHolidays = [];
        _calendarWeekend = 'Sunday';
        _calendarRoster = null;
      } else {
        _calendarRecords = [];
        _calendarHolidays = [];
        _calendarWeekend = 'Sunday';
        _calendarRoster = null;
      }
    } catch (e) {
      if (seq != _calendarRequestSeq) return;
      debugPrint('❌ Error loading calendar attendance: $e');
      _calendarError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (seq == _calendarRequestSeq) {
        _isCalendarLoading = false;
        notifyListeners();
      }
    }
  }

  void _checkTodayAttendance() {
    final now = DateTime.now();
    final index = _records.indexWhere((r) => _isSameDay(r.date, now));
    if (index != -1) {
      final todayRecord = _records[index];
      _isCheckedIn = todayRecord.checkIn != null && todayRecord.checkOut == null;
      _currentCheckInTime = todayRecord.checkIn;
      _currentLateDuration = null;
    } else {
      _isCheckedIn = false;
      _currentCheckInTime = null;
      _currentLateDuration = null;
    }
  }

  void _upsertCheckInInList(
    List<EmployeeAttendanceRecord> list,
    DateTime now,
    EmployeeAttendanceRecord newRecord,
  ) {
    list.removeWhere((r) => _isSameDay(r.date, now));
    list.insert(0, newRecord);
  }

  EmployeeAttendanceRecord? _updateCheckOutInList(
    List<EmployeeAttendanceRecord> list,
    DateTime now,
    String checkOutTime,
    String? apiWorkHours,
    double latitude,
    double longitude,
  ) {
    final index = list.indexWhere((r) => _isSameDay(r.date, now));
    if (index == -1) return null;

    final record = list[index];
    String workHours = '8h 0m';
    if (apiWorkHours != null) {
      workHours = apiWorkHours;
    } else if (record.checkIn != null) {
      try {
        final checkInDt = DateFormat('hh:mm a').parse(record.checkIn!);
        final checkInFull = DateTime(now.year, now.month, now.day, checkInDt.hour, checkInDt.minute);
        final workDuration = now.difference(checkInFull);
        workHours = '${workDuration.inHours}h ${workDuration.inMinutes % 60}m';
      } catch (_) {}
    }

    final updated = EmployeeAttendanceRecord(
      id: record.id,
      date: record.date,
      checkIn: record.checkIn,
      checkOut: checkOutTime,
      status: record.status,
      workHours: workHours,
      lateDuration: record.lateDuration,
      leaveType: record.leaveType,
      checkInSelfie: record.checkInSelfie,
      latitude: latitude,
      longitude: longitude,
    );
    list[index] = updated;
    return updated;
  }

  Future<bool> checkIn({required double latitude, required double longitude, String? imagePath, String? zoneId}) async {
    if (_isCheckedIn) return false;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.markAttendance(
        type: 'in',
        latitude: latitude,
        longitude: longitude,
        imagePath: imagePath,
        zoneId: zoneId,
      );

      final now = DateTime.now();
      final todayYmd = DateFormat('yyyy-MM-dd').format(now);
      
      final checkInTime = response['data'] != null && response['data']['check_in'] != null
          ? response['data']['check_in'] as String
          : DateFormat('hh:mm a').format(now);

      final newRecord = EmployeeAttendanceRecord(
        id: response['data'] != null && response['data']['id'] != null
            ? response['data']['id'].toString()
            : DateTime.now().millisecondsSinceEpoch.toString(),
        date: todayYmd,
        checkIn: checkInTime,
        checkOut: null,
        status: 'Present',
        workHours: null,
        lateDuration: null,
      );

      _upsertCheckInInList(_records, now, newRecord);
      _upsertCheckInInList(_calendarRecords, now, newRecord);

      _isCheckedIn = true;
      _currentCheckInTime = checkInTime;
      _currentLateDuration = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> checkOut({
    required double latitude,
    required double longitude,
    String? imagePath,
    String? zoneId,
  }) async {
    if (!hasCheckedIn) return false;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.markAttendance(
        type: 'out',
        latitude: latitude,
        longitude: longitude,
        imagePath: imagePath,
        zoneId: zoneId,
      );

      final now = DateTime.now();
      
      final checkOutTime = response['data'] != null && response['data']['check_out'] != null
          ? response['data']['check_out'] as String
          : DateFormat('hh:mm a').format(now);

      final apiWorkHours = response['data'] != null && response['data']['work_hours'] != null
          ? response['data']['work_hours'] as String
          : null;

      final updatedMain = _updateCheckOutInList(_records, now, checkOutTime, apiWorkHours, latitude, longitude);
      _updateCheckOutInList(_calendarRecords, now, checkOutTime, apiWorkHours, latitude, longitude);

      _isCheckedIn = false;
      _currentCheckInTime = updatedMain?.checkIn;
      _currentLateDuration = updatedMain?.lateDuration;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
}
