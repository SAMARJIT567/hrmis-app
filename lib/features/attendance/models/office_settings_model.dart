// ============================================================
// 📁 lib/features/attendance/models/office_settings_model.dart
// ============================================================
// Office settings model for attendance configuration
// ============================================================

class OfficeSettings {
  final String id;
  final String officeName;
  final String officeAddress;
  final double latitude;
  final double longitude;
  final String checkInTime;
  final String checkOutTime;
  final int workingHoursPerDay;
  final int breakDurationMinutes;
  final bool isCheckInRequired;
  final bool isCheckOutRequired;
  final bool isLocationTrackingEnabled;
  final bool isBiometricEnabled;
  final bool allowRemoteCheckIn;
  final bool autoApproveLeave;
  final bool sendEmailNotifications;
  final String timeZone;
  final String workingDays;
  final double allowedRadiusMeters;

  const OfficeSettings({
    required this.id,
    required this.officeName,
    required this.officeAddress,
    required this.latitude,
    required this.longitude,
    required this.checkInTime,
    required this.checkOutTime,
    required this.workingHoursPerDay,
    required this.breakDurationMinutes,
    required this.isCheckInRequired,
    required this.isCheckOutRequired,
    required this.isLocationTrackingEnabled,
    required this.isBiometricEnabled,
    required this.allowRemoteCheckIn,
    required this.autoApproveLeave,
    required this.sendEmailNotifications,
    required this.timeZone,
    required this.workingDays,
    this.allowedRadiusMeters = 100.0,
  });

  static bool _parseBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final str = value?.toString().trim().toLowerCase();
    if (str == 'true' || str == '1' || str == 'yes') return true;
    if (str == 'false' || str == '0' || str == 'no') return false;
    return fallback;
  }

  // ─── Factory from JSON ───────────────────────────────────────
  factory OfficeSettings.fromJson(Map<String, dynamic> json) {
    return OfficeSettings(
      id: json['id']?.toString() ?? 'default',
      officeName: json['office_name']?.toString() ?? '',
      officeAddress: json['office_address']?.toString() ?? '',
      latitude: double.tryParse(json['latitude']?.toString() ?? '') ?? 0.0,
      longitude: double.tryParse(json['longitude']?.toString() ?? '') ?? 0.0,
      checkInTime: json['check_in_time']?.toString() ?? '09:00 AM',
      checkOutTime: json['check_out_time']?.toString() ?? '06:00 PM',
      workingHoursPerDay: int.tryParse(json['working_hours_per_day']?.toString() ?? '') ?? 8,
      breakDurationMinutes: int.tryParse(json['break_duration_minutes']?.toString() ?? '') ?? 30,
      isCheckInRequired: _parseBool(json['is_check_in_required'], fallback: true),
      isCheckOutRequired: _parseBool(json['is_check_out_required'], fallback: true),
      isLocationTrackingEnabled: _parseBool(json['is_location_tracking_enabled'], fallback: true),
      isBiometricEnabled: _parseBool(json['is_biometric_enabled']),
      allowRemoteCheckIn: _parseBool(json['allow_remote_check_in']),
      autoApproveLeave: _parseBool(json['auto_approve_leave']),
      sendEmailNotifications: _parseBool(json['send_email_notifications'], fallback: true),
      timeZone: json['time_zone']?.toString() ?? 'Asia/Kolkata',
      workingDays: json['working_days']?.toString() ?? 'Mon-Sat',
      allowedRadiusMeters: double.tryParse(json['allowed_radius_meters']?.toString() ?? '') ?? 100.0,
    );
  }

  // ─── To JSON ──────────────────────────────────────────────────
  Map<String, dynamic> toJson() => {
    'id': id,
    'office_name': officeName,
    'office_address': officeAddress,
    'latitude': latitude,
    'longitude': longitude,
    'check_in_time': checkInTime,
    'check_out_time': checkOutTime,
    'working_hours_per_day': workingHoursPerDay,
    'break_duration_minutes': breakDurationMinutes,
    'is_check_in_required': isCheckInRequired,
    'is_check_out_required': isCheckOutRequired,
    'is_location_tracking_enabled': isLocationTrackingEnabled,
    'is_biometric_enabled': isBiometricEnabled,
    'allow_remote_check_in': allowRemoteCheckIn,
    'auto_approve_leave': autoApproveLeave,
    'send_email_notifications': sendEmailNotifications,
    'time_zone': timeZone,
    'working_days': workingDays,
    'allowed_radius_meters': allowedRadiusMeters,
  };

  // ─── Default Settings ────────────────────────────────────────
  static OfficeSettings get defaultSettings {
    return OfficeSettings(
      id: 'default',
      officeName: '',
      officeAddress: '',
      latitude: 0.0,
      longitude: 0.0,
      checkInTime: '09:00 AM',
      checkOutTime: '06:00 PM',
      workingHoursPerDay: 8,
      breakDurationMinutes: 30,
      isCheckInRequired: true,
      isCheckOutRequired: true,
      isLocationTrackingEnabled: true,
      isBiometricEnabled: false,
      allowRemoteCheckIn: false,
      autoApproveLeave: false,
      sendEmailNotifications: true,
      timeZone: 'Asia/Kolkata',
      workingDays: 'Mon-Sat',
      allowedRadiusMeters: 100.0,
    );
  }

  // ─── Copy With ────────────────────────────────────────────────
  OfficeSettings copyWith({
    String? id,
    String? officeName,
    String? officeAddress,
    double? latitude,
    double? longitude,
    String? checkInTime,
    String? checkOutTime,
    int? workingHoursPerDay,
    int? breakDurationMinutes,
    bool? isCheckInRequired,
    bool? isCheckOutRequired,
    bool? isLocationTrackingEnabled,
    bool? isBiometricEnabled,
    bool? allowRemoteCheckIn,
    bool? autoApproveLeave,
    bool? sendEmailNotifications,
    String? timeZone,
    String? workingDays,
    double? allowedRadiusMeters,
  }) {
    return OfficeSettings(
      id: id ?? this.id,
      officeName: officeName ?? this.officeName,
      officeAddress: officeAddress ?? this.officeAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      workingHoursPerDay: workingHoursPerDay ?? this.workingHoursPerDay,
      breakDurationMinutes: breakDurationMinutes ?? this.breakDurationMinutes,
      isCheckInRequired: isCheckInRequired ?? this.isCheckInRequired,
      isCheckOutRequired: isCheckOutRequired ?? this.isCheckOutRequired,
      isLocationTrackingEnabled: isLocationTrackingEnabled ?? this.isLocationTrackingEnabled,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      allowRemoteCheckIn: allowRemoteCheckIn ?? this.allowRemoteCheckIn,
      autoApproveLeave: autoApproveLeave ?? this.autoApproveLeave,
      sendEmailNotifications: sendEmailNotifications ?? this.sendEmailNotifications,
      timeZone: timeZone ?? this.timeZone,
      workingDays: workingDays ?? this.workingDays,
      allowedRadiusMeters: allowedRadiusMeters ?? this.allowedRadiusMeters,
    );
  }
}