// ============================================================
// 📁 lib/features/leave/models/leave_model.dart
// ─────────────────────────────────────────────────────────────
// Leave request data model.
// ============================================================

class LeaveRequest {
  final String id;
  final String employeeId;
  final String employeeName;
  final String department;
  final String leaveType;
  final String fromDate;
  final String toDate;
  final double days;
  final String reason;
  final String status;
  final String appliedOn;
  final String? approvedBy;
  final String? remarks;
  final String? attachment;
  final String? prefixFromDate;
  final String? prefixToDate;
  final String? suffixFromDate;
  final String? suffixToDate;
  final bool? isLeavingHq;
  final String? leavingLocation;
  final String? alternatePhoneNumber;
  final String? childName;
  final String? childBirthDate;
  final String? tourAdvance;
  final String? tourResponsibilityScope;
  final String? tourSecondaryZoneId;
  final String? halfDayOn;
  final String? halfDayType;

  const LeaveRequest({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.department,
    required this.leaveType,
    required this.fromDate,
    required this.toDate,
    required this.days,
    required this.reason,
    required this.status,
    required this.appliedOn,
    this.approvedBy,
    this.remarks,
    this.attachment,
    this.prefixFromDate,
    this.prefixToDate,
    this.suffixFromDate,
    this.suffixToDate,
    this.isLeavingHq,
    this.leavingLocation,
    this.alternatePhoneNumber,
    this.childName,
    this.childBirthDate,
    this.tourAdvance,
    this.tourResponsibilityScope,
    this.tourSecondaryZoneId,
    this.halfDayOn,
    this.halfDayType,
  });

  factory LeaveRequest.fromJson(
    Map<String, dynamic> json, {
    Map<String, String>? leaveTypeMap,
    String? defaultEmployeeName,
    String? defaultDepartment,
  }) {
    final fromDateStr = json['from_date']?.toString() ?? json['applied_from_date']?.toString() ?? '';
    final toDateStr = json['to_date']?.toString() ?? json['applied_to_date']?.toString() ?? '';
    final reasonStr = json['reason']?.toString().toLowerCase() ?? '';
    final isHalfDayVal = json['is_half_day']?.toString().toLowerCase() == 'yes' ||
                         (json['half_day'] != null && json['half_day']?.toString() != 'null' && json['half_day']?.toString().isNotEmpty == true) ||
                         reasonStr.contains('half day') ||
                         reasonStr.contains('half-day');
    double calculatedDays = isHalfDayVal ? 0.5 : 0.0;
    try {
      final rawDays = json['days'] ??
                      json['total_days'] ??
                      json['no_of_days'] ??
                      json['leave_days'] ??
                      json['duration'];
      if (rawDays != null) {
        calculatedDays = double.tryParse(rawDays.toString()) ?? (isHalfDayVal ? 0.5 : 0.0);
      } else if (isHalfDayVal) {
        calculatedDays = 0.5;
      } else {
        calculatedDays = 0.0;
      }
    } catch (_) {}

    String resolvedStatus = json['status']?.toString().toLowerCase() ?? 'pending';
    if (resolvedStatus == 'approve' || resolvedStatus == 'approved') {
      resolvedStatus = 'approved';
    } else if (resolvedStatus == 'reject' || resolvedStatus == 'rejected') {
      resolvedStatus = 'rejected';
    } else if (resolvedStatus == 'submited' || resolvedStatus == 'submitted' || resolvedStatus == 'pending') {
      resolvedStatus = 'pending';
    } else if (resolvedStatus == 'revert' || resolvedStatus == 'reverted') {
      resolvedStatus = 'reverted';
    } else if (resolvedStatus == 'closed') {
      resolvedStatus = 'closed';
    }

    String resolvedLeaveType = 'Leave';
    if (json['leave_type'] is Map && json['leave_type']['name'] != null) {
      resolvedLeaveType = json['leave_type']['name'].toString();
    } else {
      final typeId = json['leave_type_id']?.toString() ?? json['leave_type']?.toString();
      if (typeId != null && leaveTypeMap != null && leaveTypeMap.containsKey(typeId)) {
        resolvedLeaveType = leaveTypeMap[typeId]!;
      } else if (json['leave_type_name'] != null) {
        resolvedLeaveType = json['leave_type_name'].toString();
      } else if (typeId != null && typeId.isNotEmpty) {
        resolvedLeaveType = typeId;
      }
    }

    String resolvedEmpName = defaultEmployeeName ?? 'Employee';
    if (json['emp_info'] is Map && json['emp_info']['name'] != null) {
      resolvedEmpName = json['emp_info']['name'].toString();
    } else if (json['user'] is Map && json['user']['name'] != null) {
      resolvedEmpName = json['user']['name'].toString();
    } else if (json['emp_name'] != null) {
      resolvedEmpName = json['emp_name'].toString();
    }

    String resolvedDept = defaultDepartment ?? '';
    if (json['emp_info'] is Map &&
        json['emp_info']['employee'] is Map &&
        json['emp_info']['employee']['department'] is Map) {
      resolvedDept = json['emp_info']['employee']['department']['name']?.toString() ?? resolvedDept;
    } else if (json['department'] != null) {
      resolvedDept = json['department'].toString();
    }

    String appliedOnStr = '';
    if (json['created_at'] != null) {
      final rawCreated = json['created_at'].toString();
      try {
        final dt = DateTime.parse(rawCreated);
        appliedOnStr = '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
      } catch (_) {
        appliedOnStr = rawCreated.length >= 10 ? rawCreated.substring(0, 10) : rawCreated;
      }
    }

    final rawAttachment = json['attachments']?.toString() ?? json['attachment']?.toString();
    final attachment = (rawAttachment != null && rawAttachment.isNotEmpty && rawAttachment != 'null')
        ? rawAttachment
        : null;

    String? cleanNullable(dynamic val) {
      if (val == null) return null;
      final s = val.toString().trim();
      return (s.isEmpty || s == 'null') ? null : s;
    }

    bool? parseLeavingHq(dynamic val) {
      if (val == null) return null;
      if (val is bool) return val;
      if (val is num) return val != 0;
      final s = val.toString().trim().toLowerCase();
      if (s == '1' || s == 'true' || s == 'yes' || s == 'on') return true;
      if (s == '0' || s == 'false' || s == 'no') return false;
      return null;
    }

    return LeaveRequest(
      id: json['id']?.toString() ?? '',
      employeeId: json['employee_id']?.toString() ?? json['user_id']?.toString() ?? json['emp_id']?.toString() ?? json['emp_code']?.toString() ?? '',
      employeeName: resolvedEmpName,
      department: resolvedDept,
      leaveType: resolvedLeaveType,
      fromDate: fromDateStr,
      toDate: toDateStr,
      days: calculatedDays,
      reason: json['reason']?.toString() ?? '',
      status: resolvedStatus,
      appliedOn: appliedOnStr,
      approvedBy: json['approved_by']?.toString(),
      remarks: json['remarks']?.toString(),
      attachment: attachment,
      prefixFromDate: cleanNullable(json['prefix_from_date']),
      prefixToDate: cleanNullable(json['prefix_to_date']),
      suffixFromDate: cleanNullable(json['suffix_from_date']),
      suffixToDate: cleanNullable(json['suffix_to_date']),
      isLeavingHq: parseLeavingHq(json['is_leaving_hq']),
      leavingLocation: cleanNullable(json['leaving_location']),
      alternatePhoneNumber: cleanNullable(json['alternate_phone_number']),
      childName: cleanNullable(json['child_name']),
      childBirthDate: cleanNullable(json['child_DOB'] ?? json['birthdate']),
      tourAdvance: cleanNullable(json['tour_advance']),
      tourResponsibilityScope: cleanNullable(json['tour_responsibility_scope']),
      tourSecondaryZoneId: cleanNullable(json['tour_secondary_zone_id']),
      halfDayOn: cleanNullable(json['half_day_on'] ?? json['half_day']),
      halfDayType: cleanNullable(json['is_half_type'] ?? json['half_day_type']),
    );
  }
}

class LeavePolicy {
  final String id;
  final String title;
  final String description;
  final int totalDays;
  final int usedDays;
  final String iconName;
  final int colorValue;
  final bool allowBackdate;
  final bool documentMandate;
  final bool isSandwich;
  final int minAllowed;
  final int maxAllowed;
  final bool isTour;
  final String? gender;
  final bool restrictedHoliday;

  const LeavePolicy({
    required this.id,
    required this.title,
    required this.description,
    required this.totalDays,
    this.usedDays = 0,
    required this.iconName,
    required this.colorValue,
    this.allowBackdate = false,
    this.documentMandate = false,
    this.isSandwich = false,
    this.minAllowed = 0,
    this.maxAllowed = 0,
    this.isTour = false,
    this.gender,
    this.restrictedHoliday = false,
  });

  LeavePolicy copyWith({
    int? totalDays,
    int? usedDays,
    bool? allowBackdate,
    bool? documentMandate,
    bool? isSandwich,
    int? minAllowed,
    int? maxAllowed,
    bool? isTour,
    String? gender,
    bool? restrictedHoliday,
  }) {
    return LeavePolicy(
      id: id,
      title: title,
      description: description,
      totalDays: totalDays ?? this.totalDays,
      usedDays: usedDays ?? this.usedDays,
      iconName: iconName,
      colorValue: colorValue,
      allowBackdate: allowBackdate ?? this.allowBackdate,
      documentMandate: documentMandate ?? this.documentMandate,
      isSandwich: isSandwich ?? this.isSandwich,
      minAllowed: minAllowed ?? this.minAllowed,
      maxAllowed: maxAllowed ?? this.maxAllowed,
      isTour: isTour ?? this.isTour,
      gender: gender ?? this.gender,
      restrictedHoliday: restrictedHoliday ?? this.restrictedHoliday,
    );
  }
}

class CompOffCredit {
  final String id;
  final String employeeId;
  final String employeeName;
  final String dutyDate;
  final String expiryDate;
  final String reason;
  final String status; // pending, approved, used, lapsed
  final String attachment;
  final String? duration;

  const CompOffCredit({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.dutyDate,
    required this.expiryDate,
    required this.reason,
    required this.status,
    required this.attachment,
    this.duration,
  });

  CompOffCredit copyWith({String? status}) {
    return CompOffCredit(
      id: id,
      employeeId: employeeId,
      employeeName: employeeName,
      dutyDate: dutyDate,
      expiryDate: expiryDate,
      reason: reason,
      status: status ?? this.status,
      attachment: attachment,
      duration: duration,
    );
  }
}
