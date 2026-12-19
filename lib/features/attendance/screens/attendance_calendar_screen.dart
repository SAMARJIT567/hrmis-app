// ============================================================
// 📁 lib/features/attendance/screens/attendance_calendar_screen.dart
// ============================================================
// Calendar Screen - NO BOTTOM NAVIGATION (Parent se milega)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../providers/employee_attendance_provider.dart';
import '../../leave/providers/leave_provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/adaptive_app_bar.dart';

class _CalendarDayStatus {
  final String? status;
  final String? leaveTypeName;
  final bool isPending;

  const _CalendarDayStatus({
    this.status,
    this.leaveTypeName,
    this.isPending = false,
  });
}

class AttendanceCalendarScreen extends StatefulWidget {
  const AttendanceCalendarScreen({super.key});

  @override
  State<AttendanceCalendarScreen> createState() => _AttendanceCalendarScreenState();
}

class _AttendanceCalendarScreenState extends State<AttendanceCalendarScreen> {
  late DateTime _currentMonth;
  late DateTime _selectedDate;

  static DateTime _normalizeDate(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth = DateTime(now.year, now.month, 1);
    _selectedDate = _normalizeDate(now);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EmployeeAttendanceProvider>().loadCalendarAttendance(
        month: DateFormat('MM').format(_currentMonth),
        year: DateFormat('yyyy').format(_currentMonth),
      );
      context.read<LeaveProvider>().loadLeaves();
    });
  }

  void _onMonthChanged(DateTime newMonth) {
    final normalized = DateTime(newMonth.year, newMonth.month, 1);
    setState(() {
      _currentMonth = normalized;
    });
    context.read<EmployeeAttendanceProvider>().loadCalendarAttendance(
      month: DateFormat('MM').format(normalized),
      year: DateFormat('yyyy').format(normalized),
    );
  }

  bool _isTourLeave(String leaveType, LeaveProvider leaveProv) {
    final lower = leaveType.toLowerCase();
    if (lower.contains('tour')) return true;
    for (final p in leaveProv.policies) {
      if (p.title.toLowerCase() == lower && p.isTour) return true;
    }
    return false;
  }

  Map<DateTime, _CalendarDayStatus> _buildMonthStatusMap(
    EmployeeAttendanceProvider attendanceProv,
    LeaveProvider leaveProv,
  ) {
    final monthStart = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final monthEnd = DateTime(_currentMonth.year, _currentMonth.month, daysInMonth);

    final Map<DateTime, EmployeeAttendanceRecord> recordMap = {};
    for (final record in attendanceProv.calendarRecords) {
      final parsed = EmployeeAttendanceProvider.parseDate(record.date);
      if (parsed != null) {
        final key = _normalizeDate(parsed);
        recordMap.putIfAbsent(key, () => record);
      }
    }

    final Set<DateTime> holidaySet = {};
    for (final h in attendanceProv.calendarHolidays) {
      final parsed = EmployeeAttendanceProvider.parseDate(h);
      if (parsed != null) {
        holidaySet.add(_normalizeDate(parsed));
      }
    }

    final Map<DateTime, _CalendarDayStatus> leaveMap = {};
    for (final req in leaveProv.allRequests) {
      final reqStatus = req.status.toLowerCase();
      if (reqStatus != 'approved') continue;

      final fromParsed = EmployeeAttendanceProvider.parseDate(req.fromDate);
      final toParsed = EmployeeAttendanceProvider.parseDate(req.toDate);
      if (fromParsed == null || toParsed == null) continue;

      final from = _normalizeDate(fromParsed);
      final to = _normalizeDate(toParsed);
      if (to.isBefore(monthStart) || from.isAfter(monthEnd)) continue;

      final start = from.isBefore(monthStart) ? monthStart : from;
      final end = to.isAfter(monthEnd) ? monthEnd : to;

      final bool isTour = _isTourLeave(req.leaveType, leaveProv);
      final bool isHalfDay = !isTour &&
          (req.days == 0.5 ||
              req.reason.toLowerCase().contains('half day') ||
              req.leaveType.toLowerCase().contains('half day'));

      final String leaveStatus = isTour
          ? 'Tour'
          : (isHalfDay ? 'Half Day' : 'Leave');
      final bool isPending = reqStatus == 'pending';

      for (DateTime d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
        final existing = leaveMap[d];
        // Prefer approved leave over pending leave if they overlap
        if (existing == null || (existing.isPending && !isPending)) {
          leaveMap[d] = _CalendarDayStatus(
            status: leaveStatus,
            leaveTypeName: leaveStatus == 'Leave' ? req.leaveType : null,
            isPending: isPending,
          );
        }
      }
    }

    final now = DateTime.now();
    final todayDate = _normalizeDate(now);
    final Map<DateTime, _CalendarDayStatus> result = {};

    for (int i = 1; i <= daysInMonth; i++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, i);

      // 1. Approved/pending leave or tour (past or future)
      final leaveInfo = leaveMap[date];
      if (leaveInfo != null) {
        result[date] = leaveInfo;
        continue;
      }

      // 2. Attendance record from backend (today or past)
      if (!date.isAfter(todayDate)) {
        final rec = recordMap[date];
        if (rec != null) {
          result[date] = _CalendarDayStatus(
            status: rec.status,
            leaveTypeName: rec.status == 'Leave' ? (rec.leaveType ?? 'Leave') : null,
          );
          continue;
        }
      }

      // 3. Backend holidays (past or future)
      if (holidaySet.contains(date)) {
        result[date] = const _CalendarDayStatus(status: 'Holiday');
        continue;
      }

      // 4. Backend weekend / roster week-off (past or future)
      if (attendanceProv.isWeekendDay(date)) {
        result[date] = const _CalendarDayStatus(status: 'Weekend');
        continue;
      }

      // 5. Past working day with no record -> Absent
      if (date.isBefore(todayDate)) {
        result[date] = const _CalendarDayStatus(status: 'Absent');
        continue;
      }

      // 6. Today or future working day with no record
      result[date] = const _CalendarDayStatus(status: null);
    }

    return result;
  }

  Color getStatusColor(String? status) {
    if (status == null) return AppColors.border;
    switch (status) {
      case 'Present':
      case 'Late':
      case 'Late In': return const Color(0xFF10B981); // Emerald Green
      case 'Absent': return const Color(0xFFEF4444);  // Coral Red
      case 'Leave': return const Color(0xFF8B5CF6);   // Violet
      case 'Tour': return const Color(0xFF0EA5E9);    // Sky Blue
      case 'Half Day': return const Color(0xFFF59E0B);// Amber
      case 'Early Out': return const Color(0xFF6366F1);// Indigo
      case 'Holiday': return const Color(0xFF14B8A6); // Teal
      case 'Weekend': return const Color(0xFF94A3B8); // Cool Slate Grey
      default: return AppColors.textTertiary;
    }
  }

  String getStatusCode(String? status) {
    if (status == null) return '';
    switch (status) {
      case 'Present':
      case 'Late':
      case 'Late In':
        return 'P';
      case 'Absent':
        return 'A';
      case 'Leave':
        return 'L';
      case 'Holiday':
        return 'H';
      case 'Weekend':
        return 'WE';
      case 'Tour':
        return 'T';
      case 'Half Day':
        return 'HD';
      case 'Early Out':
        return 'EO';
      default:
        return '';
    }
  }

  String getStatusIcon(String? status) {
    if (status == null) return '-';
    switch (status) {
      case 'Present':
      case 'Late':
      case 'Late In': return '✓';
      case 'Absent': return '✗';
      case 'Leave': return '🌴';
      case 'Holiday': return '🎉';
      case 'Weekend': return 'WE';
      case 'Tour': return 'T';
      case 'Half Day': return 'hd';
      case 'Early Out': return 'EO';
      default: return '•';
    }
  }

  String getStatusDisplay(String? status) {
    if (status == null) return 'No Record';
    if (status == 'Late' || status == 'Late In') return 'Present';
    return status;
  }

  void _previousMonth() {
    _onMonthChanged(DateTime(_currentMonth.year, _currentMonth.month - 1));
  }

  void _nextMonth() {
    _onMonthChanged(DateTime(_currentMonth.year, _currentMonth.month + 1));
  }

  @override
  Widget build(BuildContext context) {
    final attendanceProv = context.watch<EmployeeAttendanceProvider>();
    final leaveProv = context.watch<LeaveProvider>();
    final monthStatusMap = _buildMonthStatusMap(attendanceProv, leaveProv);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AdaptiveAppBar(
        title: Text(
          'Attendance Calendar',
          style: GoogleFonts.poppins(fontSize: 18.sp, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        leading: Navigator.canPop(context)
            ? Material(
                type: MaterialType.transparency,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primary),
                  onPressed: () => Navigator.pop(context),
                ),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              attendanceProv.loadCalendarAttendance(
                month: DateFormat('MM').format(_currentMonth),
                year: DateFormat('yyyy').format(_currentMonth),
              ),
              leaveProv.loadLeaves(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            child: Column(
              children: [
                _buildMonthSelector(),
                if (attendanceProv.isCalendarLoading)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 4.h),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4.r),
                      child: LinearProgressIndicator(
                        minHeight: 2.5.h,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                if (attendanceProv.calendarError != null)
                  _buildErrorBanner(attendanceProv),
                _buildLegend(),
                _buildCalendar(monthStatusMap),
                _buildSummaryCards(monthStatusMap),
                _buildSelectedDateInfo(monthStatusMap),
                SizedBox(height: 20.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner(EmployeeAttendanceProvider attendanceProv) {
    return Container(
      margin: EdgeInsets.fromLTRB(12.r, 8.r, 12.r, 0),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18.sp, color: AppColors.error),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              attendanceProv.calendarError!,
              style: GoogleFonts.poppins(fontSize: 11.sp, color: AppColors.error),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () {
              attendanceProv.loadCalendarAttendance(
                month: DateFormat('MM').format(_currentMonth),
                year: DateFormat('yyyy').format(_currentMonth),
              );
            },
            child: Text('Retry', style: GoogleFonts.poppins(fontSize: 11.sp, fontWeight: FontWeight.w600, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Container(
      margin: EdgeInsets.fromLTRB(12.r, 12.r, 12.r, 0),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: AppColors.primary),
            onPressed: _previousMonth,
            iconSize: 24.sp,
          ),
          Text(
            DateFormat('MMMM yyyy').format(_currentMonth),
            style: GoogleFonts.poppins(fontSize: 14.sp, fontWeight: FontWeight.w600, color: AppColors.primary),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, color: AppColors.primary),
            onPressed: _nextMonth,
            iconSize: 24.sp,
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    final legendItems = [
      {'status': 'Present', 'color': getStatusColor('Present')},
      {'status': 'Absent', 'color': getStatusColor('Absent')},
      {'status': 'Leave', 'color': getStatusColor('Leave')},
      {'status': 'Half Day', 'color': getStatusColor('Half Day')},
      {'status': 'Early Out', 'color': getStatusColor('Early Out')},
      {'status': 'Tour', 'color': getStatusColor('Tour')},
      {'status': 'Holiday', 'color': getStatusColor('Holiday')},
      {'status': 'Weekend', 'color': getStatusColor('Weekend')},
    ];

    return Container(
      margin: EdgeInsets.all(12.r),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8.w,
        runSpacing: 4.h,
        children: legendItems.map((item) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8.r, height: 8.r,
                decoration: BoxDecoration(color: item['color'] as Color, shape: BoxShape.circle),
              ),
              SizedBox(width: 3.w),
              Text(
                item['status'] as String,
                style: GoogleFonts.poppins(fontSize: 9.sp, color: AppColors.textSecondary),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCalendar(Map<DateTime, _CalendarDayStatus> monthStatusMap) {
    final todayDate = _normalizeDate(DateTime.now());
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 12.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.border),
      ),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _currentMonth,
        currentDay: todayDate,
        headerVisible: false, // We use the month selector in the AppBar
        calendarFormat: CalendarFormat.month,
        startingDayOfWeek: StartingDayOfWeek.sunday,
        daysOfWeekHeight: 28.h,
        rowHeight: 54.h,
        selectedDayPredicate: (day) {
          return isSameDay(_selectedDate, _normalizeDate(day));
        },
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDate = _normalizeDate(selectedDay);
            _currentMonth = DateTime(focusedDay.year, focusedDay.month, 1);
          });
        },
        onPageChanged: (focusedDay) {
          _onMonthChanged(DateTime(focusedDay.year, focusedDay.month, 1));
        },
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: GoogleFonts.poppins(fontSize: 10.sp, fontWeight: FontWeight.w600, color: AppColors.primary),
          weekendStyle: GoogleFonts.poppins(fontSize: 10.sp, fontWeight: FontWeight.w600, color: AppColors.primary),
        ),
        calendarStyle: const CalendarStyle(
          isTodayHighlighted: false,
          outsideDaysVisible: false,
        ),
        calendarBuilders: CalendarBuilders(
          prioritizedBuilder: (context, day, focusedDay) {
            if (day.month != focusedDay.month) {
              return const SizedBox.shrink(); // Hide outside days
            }

            final date = _normalizeDate(day);
            final isToday = date == todayDate;
            final isSelected = isSameDay(_selectedDate, date);
            final dayInfo = monthStatusMap[date];
            final displayStatus = dayInfo?.status ?? '';

            // Determine color and text color matching web registry look
            final isNeutralOff = displayStatus == 'Weekend' || displayStatus == 'Holiday';
            Color cellBgColor = isSelected
                ? AppColors.primary.withValues(alpha: 0.15)
                : Colors.grey.withValues(alpha: 0.12);
            Color textColor = isSelected && displayStatus.isEmpty
                ? AppColors.primary
                : AppColors.textPrimary;
            Border? border;

            if (displayStatus.isNotEmpty) {
              if (isNeutralOff) {
                cellBgColor = const Color(0xFFF1F5F9);
                textColor = const Color(0xFF334155);
                border = Border.all(color: const Color(0xFFCBD5E1), width: 1.r);
              } else {
                cellBgColor = dayInfo?.isPending == true
                    ? getStatusColor(displayStatus).withValues(alpha: 0.55)
                    : getStatusColor(displayStatus);
                textColor = Colors.white;
              }
            }

            if (isSelected) {
              border = Border.all(color: AppColors.primary, width: 2.2.r);
            } else if (isToday) {
              border = Border.all(color: Colors.redAccent, width: 2.r);
            }

            final statusCode = getStatusCode(displayStatus.isEmpty ? null : displayStatus);

            return Center(
              child: Container(
                width: 34.r,
                height: 34.r,
                decoration: BoxDecoration(
                  color: cellBgColor,
                  shape: BoxShape.circle,
                  border: border,
                ),
                child: Center(
                  child: Text(
                    statusCode.isNotEmpty ? statusCode : '${day.day}',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCards(Map<DateTime, _CalendarDayStatus> monthStatusMap) {
    int present = 0;
    int absent = 0;
    int leave = 0;
    int holiday = 0;
    int weekend = 0;
    int tour = 0;
    int halfDay = 0;
    int earlyOut = 0;

    for (final dayInfo in monthStatusMap.values) {
      switch (dayInfo.status) {
        case 'Present':
        case 'Late':
        case 'Late In':
          present++;
          break;
        case 'Absent':
          absent++;
          break;
        case 'Leave':
          leave++;
          break;
        case 'Holiday':
          holiday++;
          break;
        case 'Weekend':
          weekend++;
          break;
        case 'Tour':
          tour++;
          break;
        case 'Half Day':
          halfDay++;
          break;
        case 'Early Out':
          earlyOut++;
          break;
      }
    }

    final summaryItems = [
      {'label': 'Present', 'count': present, 'code': 'P', 'color': getStatusColor('Present')},
      {'label': 'Absent', 'count': absent, 'code': 'A', 'color': getStatusColor('Absent')},
      {'label': 'On Leave', 'count': leave, 'code': 'L', 'color': getStatusColor('Leave')},
      {'label': 'Weekend', 'count': weekend, 'code': 'WE', 'color': getStatusColor('Weekend')},
      {'label': 'Holiday', 'count': holiday, 'code': 'H', 'color': getStatusColor('Holiday')},
      {'label': 'Half Day', 'count': halfDay, 'code': 'HD', 'color': getStatusColor('Half Day')},
      {'label': 'Early Out', 'count': earlyOut, 'code': 'EO', 'color': getStatusColor('Early Out')},
      {'label': 'Tour', 'count': tour, 'code': 'T', 'color': getStatusColor('Tour')},
    ];

    return Container(
      margin: EdgeInsets.all(12.r),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Attendance Summary',
            style: GoogleFonts.poppins(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 12.h),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: summaryItems.length,
            separatorBuilder: (_, __) => Divider(color: AppColors.border, height: 1.h),
            itemBuilder: (context, index) {
              final item = summaryItems[index];
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 8.h),
                child: Row(
                  children: [
                    Container(
                      width: 28.w,
                      height: 28.h,
                      decoration: BoxDecoration(
                        color: (item['color'] as Color).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6.r),
                        border: Border.all(color: (item['color'] as Color).withValues(alpha: 0.4)),
                      ),
                      child: Center(
                        child: Text(
                          item['code'] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                            color: item['color'] as Color,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      item['label'] as String,
                      style: GoogleFonts.poppins(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: (item['color'] as Color).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        '${item['count']} Day(s)',
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                          color: item['color'] as Color,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedDateInfo(Map<DateTime, _CalendarDayStatus> monthStatusMap) {
    final normalizedSelected = _normalizeDate(_selectedDate);
    final dayInfo = monthStatusMap[normalizedSelected];
    final status = dayInfo?.status;
    final statusColor = getStatusColor(status);
    final todayDate = _normalizeDate(DateTime.now());
    final isFutureNoRecord = normalizedSelected.isAfter(todayDate) && status == null;
    final statusLabel = dayInfo?.isPending == true
        ? '${getStatusDisplay(status)} (Pending)'
        : getStatusDisplay(status);

    return Container(
      margin: EdgeInsets.fromLTRB(12.r, 0, 12.r, 16.r),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        gradient: isFutureNoRecord ? null : AppColors.primaryGradient,
        color: isFutureNoRecord ? AppColors.surfaceVariant : null,
        borderRadius: BorderRadius.circular(12.r),
        border: isFutureNoRecord ? Border.all(color: AppColors.border) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40.w, height: 40.h,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10.r)),
            child: Center(
              child: Text('${normalizedSelected.day}', style: GoogleFonts.poppins(fontSize: 18.sp, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, dd MMM yyyy').format(normalizedSelected),
                  style: GoogleFonts.poppins(fontSize: 11.sp, color: isFutureNoRecord ? AppColors.textSecondary : Colors.white70),
                ),
                Text(
                  isFutureNoRecord ? 'Future Date - No Record' : 'Status: $statusLabel',
                  style: GoogleFonts.poppins(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: isFutureNoRecord ? AppColors.textSecondary : Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 32.w, height: 32.h,
            decoration: BoxDecoration(
              color: isFutureNoRecord ? AppColors.border : statusColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                getStatusIcon(isFutureNoRecord ? null : status),
                style: TextStyle(fontSize: 16.sp, color: isFutureNoRecord ? AppColors.textTertiary : Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}