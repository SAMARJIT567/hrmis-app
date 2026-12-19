// ============================================================
// 📁 lib/core/utils/helpers.dart
// ─────────────────────────────────────────────────────────────
// Utility functions and helpers used across the app.
// ============================================================

import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:intl/intl.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../services/permission_service.dart';

class AppHelpers {
  AppHelpers._();

  // ─── Date Formatters ──────────────────────────────────────────
  static String formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  static String formatDateShort(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  static String formatTime(DateTime time) {
    return DateFormat('hh:mm a').format(time);
  }

  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }

  static String formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  // ─── Greeting based on time of day ────────────────────────────
  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return AppStrings.goodMorning;
    if (hour < 17) return AppStrings.goodAfternoon;
    return AppStrings.goodEvening;
  }

  // ─── Avatar Initials ──────────────────────────────────────────
  static String getInitials(String name) {
    if (name.trim().isEmpty) return '';
    final parts = name.trim().split(' ');
    final activeParts = parts.where((p) => p.isNotEmpty).toList();
    if (activeParts.isEmpty) return '';
    if (activeParts.length == 1) return activeParts[0][0].toUpperCase();
    return (activeParts[0][0] + activeParts.last[0]).toUpperCase();
  }

  // ─── Avatar Background Color ──────────────────────────────────
  static Color getAvatarColor(String name) {
    final colors = [
      const Color(0xFF1E40AF),
      const Color(0xFF7C3AED),
      const Color(0xFF059669),
      const Color(0xFFD97706),
      const Color(0xFFDC2626),
      const Color(0xFF0891B2),
      const Color(0xFF65A30D),
      const Color(0xFFDB2777),
    ];
    if (name.trim().isEmpty) return AppColors.primary;
    final index = name.trim().codeUnitAt(0) % colors.length;
    return colors[index];
  }

  // ─── Leave Status Color ───────────────────────────────────────
  static Color getLeaveStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.leaveApproved;
      case 'rejected':
        return AppColors.leaveRejected;
      default:
        return AppColors.leavePending;
    }
  }

  static Color getLeaveStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.successLight;
      case 'rejected':
        return AppColors.errorLight;
      default:
        return AppColors.warningLight;
    }
  }

  // ─── Attendance Status Color ──────────────────────────────────
  static Color getAttendanceColor(String status) {
    switch (status.toLowerCase()) {
      case 'present':
        return AppColors.attendancePresent;
      case 'absent':
        return AppColors.attendanceAbsent;
      case 'late':
        return AppColors.attendanceLate;
      case 'leave':
        return AppColors.attendanceLeave;
      default:
        return AppColors.textSecondary;
    }
  }

  // ─── SnackBar helpers ─────────────────────────────────────────
  static void showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Dialog for System / Database / Admin issues ──────────────
  static void showAdminContactDialog(
    BuildContext context, {
    String title = 'System Notice',
    String message = 'A required server configuration or database record is missing. Please contact your system administrator for assistance.',
  }) {
    if (!kIsWeb && Platform.isIOS) {
      showCupertinoDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(title),
          content: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(message),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.admin_panel_settings_rounded,
                color: Color(0xFFDC2626),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF4B5563),
            height: 1.45,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  static void showError(BuildContext context, String message) {
    final lower = message.toLowerCase();
    final bool isAdminIssue = lower.contains('base table or view not found') ||
        lower.contains('sqlstate') ||
        lower.contains('queryexception') ||
        lower.contains('pdoexception') ||
        lower.contains('daily_att') ||
        lower.contains('server configuration error');

    if (isAdminIssue) {
      showAdminContactDialog(
        context,
        title: 'Contact Administrator',
        message: 'A required server configuration or database component is missing. Please contact your system administrator for assistance.',
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Department Icon ──────────────────────────────────────────
  static IconData getDepartmentIcon(String department) {
    switch (department.toLowerCase()) {
      case 'engineering':
        return Icons.code_rounded;
      case 'design':
        return Icons.design_services_rounded;
      case 'marketing':
        return Icons.campaign_rounded;
      case 'finance':
        return Icons.account_balance_rounded;
      case 'hr':
        return Icons.people_rounded;
      case 'sales':
        return Icons.trending_up_rounded;
      case 'operations':
        return Icons.settings_rounded;
      case 'legal':
        return Icons.gavel_rounded;
      default:
        return Icons.business_rounded;
    }
  }

  // ─── Leave Icon ───────────────────────────────────────────────
  static IconData getLeaveIcon(String iconName) {
    switch (iconName) {
      case 'event_note_rounded':
        return Icons.event_note_rounded;
      case 'medical_services_outlined':
      case 'medical_services_rounded':
        return Icons.medical_services_rounded;
      case 'beach_access_rounded':
        return Icons.beach_access_rounded;
      case 'pregnant_woman_rounded':
        return Icons.pregnant_woman_rounded;
      case 'child_care_rounded':
        return Icons.child_care_rounded;
      case 'celebration_rounded':
        return Icons.celebration_rounded;
      case 'heart_broken_rounded':
        return Icons.heart_broken_rounded;
      case 'history_edu_rounded':
        return Icons.history_edu_rounded;
      case 'flight_takeoff_rounded':
        return Icons.flight_takeoff_rounded;
      default:
        return Icons.help_outline;
    }
  }

  // ─── Adaptive Dialogs & Pickers ───────────────────────────────
  static Future<void> showAdaptiveDialog(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'OK',
    String? cancelText,
    VoidCallback? onConfirm,
    bool isDestructive = false,
    bool barrierDismissible = true,
  }) async {
    if (!kIsWeb && Platform.isIOS) {
      await showCupertinoDialog<void>(
        context: context,
        barrierDismissible: barrierDismissible,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(title),
          content: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(message),
          ),
          actions: [
            if (cancelText != null)
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(ctx),
                child: Text(cancelText),
              ),
            CupertinoDialogAction(
              isDestructiveAction: isDestructive,
              isDefaultAction: !isDestructive,
              onPressed: () {
                Navigator.pop(ctx);
                onConfirm?.call();
              },
              child: Text(confirmText),
            ),
          ],
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title),
        content: Text(message),
        actions: [
          if (cancelText != null)
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(cancelText),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm?.call();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isDestructive ? AppColors.error : AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(confirmText),
          ),
        ],
      ),
    );
  }

  static Future<bool> showAdaptiveConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = false,
  }) async {
    if (!kIsWeb && Platform.isIOS) {
      final result = await showCupertinoDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(title),
          content: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(message),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(cancelText),
            ),
            CupertinoDialogAction(
              isDestructiveAction: isDestructive,
              isDefaultAction: !isDestructive,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(confirmText),
            ),
          ],
        ),
      );
      return result ?? false;
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelText),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isDestructive ? AppColors.error : AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<void> showPermissionDeniedDialog(
    BuildContext context, {
    required String title,
    required String message,
    bool openLocationSettings = false,
  }) {
    return showAdaptiveDialog(
      context,
      title: title,
      message: message,
      confirmText: 'Open Settings',
      cancelText: 'Cancel',
      onConfirm: () {
        if (openLocationSettings) {
          PermissionService().openLocationSettings();
        } else {
          PermissionService().openAppSettings();
        }
      },
    );
  }

  static Future<DateTime?> showAdaptiveDatePicker(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
    VoidCallback? onClear,
  }) async {
    final safeFirstDate = DateTime(firstDate.year, firstDate.month, firstDate.day);
    final normLast = DateTime(lastDate.year, lastDate.month, lastDate.day);
    final safeLastDate = safeFirstDate.isAfter(normLast) ? safeFirstDate : normLast;
    DateTime clampedInitial = DateTime(initialDate.year, initialDate.month, initialDate.day);
    if (clampedInitial.isBefore(safeFirstDate)) {
      clampedInitial = safeFirstDate;
    } else if (clampedInitial.isAfter(safeLastDate)) {
      clampedInitial = safeLastDate;
    }

    if (!kIsWeb && Platform.isIOS) {
      DateTime selectedDate = clampedInitial;
      return await showCupertinoModalPopup<DateTime>(
        context: context,
        builder: (ctx) => Container(
          height: 300,
          color: Colors.white,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    if (onClear != null)
                      CupertinoButton(
                        onPressed: () {
                          onClear();
                          Navigator.pop(ctx);
                        },
                        child: const Text(
                          'Clear',
                          style: TextStyle(color: CupertinoColors.destructiveRed),
                        ),
                      ),
                    CupertinoButton(
                      onPressed: () => Navigator.pop(ctx, selectedDate),
                      child: const Text(
                        'Done',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: clampedInitial,
                    minimumDate: safeFirstDate,
                    maximumDate: safeLastDate,
                    onDateTimeChanged: (date) => selectedDate = date,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (onClear != null) {
      DateTime selectedDate = clampedInitial;
      return await showDialog<DateTime>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CalendarDatePicker(
                  initialDate: clampedInitial,
                  firstDate: safeFirstDate,
                  lastDate: safeLastDate,
                  onDateChanged: (date) => selectedDate = date,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          onClear();
                          Navigator.pop(ctx);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red.shade600,
                        ),
                        child: const Text('Clear Date'),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, selectedDate),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: safeFirstDate,
      lastDate: safeLastDate,
    );
  }

  // ─── Haptics ──────────────────────────────────────────────────
  static Future<void> hapticLight() => HapticFeedback.lightImpact();

  static Future<void> hapticSelection() => HapticFeedback.selectionClick();
}