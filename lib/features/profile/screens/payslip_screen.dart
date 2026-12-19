// ============================================================
// 📁 lib/features/profile/screens/payslip_screen.dart
// ============================================================
// 100% Native In-App Payslip View Screen
// Displays monthly payslip details with Month & Year selectors (2025 onwards)
// ============================================================

import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/widgets/adaptive_app_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/payslip_model.dart';

class PayslipScreen extends StatefulWidget {
  const PayslipScreen({super.key});

  @override
  State<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends State<PayslipScreen> {
  final List<String> _months = const [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  late final List<int> _years;
  late int _selectedMonth;
  late int _selectedYear;

  NativePayslipData? _payslip;
  final Map<String, NativePayslipData> _payslipCache = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<int> _getAvailableMonthsForYear(int year) {
    final now = DateTime.now();
    final maxMonth = (year == now.year) ? now.month : 12;
    return List.generate(maxMonth, (index) => index + 1);
  }

  List<int> get _availableMonthIndices => _getAvailableMonthsForYear(_selectedYear);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();

    final int currentYear = now.year;
    // Dynamic list of years (current year and previous 5 years)
    _years = List.generate(6, (i) => currentYear - i);

    // Initial dynamic values
    _selectedYear = currentYear;
    _selectedMonth = now.month;

    // Refresh user profile to ensure bank details, IFSC, and PAN are fresh in memory
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AuthProvider>().fetchProfile(silent: true);
      }
    });

    // Dynamically find and load the latest generated payslip
    _loadLatestAvailablePayslip();
  }

  bool _isValidPayslipHtml(String html) {
    if (html.isEmpty) return false;
    if (html.contains('Salary Not Generated')) return false;
    if (html.contains('Please select a Month and Year')) return false;
    if (html.contains('Class &quot;NumberFormatter&quot; not found')) return false;
    if (html.contains('Attempt to read property &quot;salaryTrans&quot; on null')) return false;
    if (html.contains('Attempt to read property &quot;month&quot; on null')) return false;
    if (html.contains('name="password"') || html.contains('Sign in to your account')) return false;
    return true;
  }

  Future<void> _loadLatestAvailablePayslip() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final now = DateTime.now();
    final int currentYear = now.year;
    final int currentMonth = now.month;

    int testYear = currentYear;
    int testMonth = currentMonth;
    NativePayslipData? foundData;
    int foundMonth = testMonth;
    int foundYear = testYear;

    // Search backwards up to 6 recent months for the latest available payslip
    for (int i = 0; i < 6; i++) {
      if (!mounted) break;
      try {
        debugPrint('🔍 [Payslip] Checking availability for: $testMonth/$testYear');
        final html = await ApiService().fetchPayslipHtml(
          month: testMonth,
          year: testYear,
        );
        if (!mounted) break;

        if (_isValidPayslipHtml(html)) {
          final data = NativePayslipData.fromHtml(
            html,
            month: testMonth,
            year: testYear,
          );
          if (data.netSalary != '₹0.00' || data.grossSalary != '₹0.00' || data.empCode.isNotEmpty) {
            foundData = data;
            foundMonth = data.month;
            foundYear = data.year;
            _payslipCache['$foundYear-$foundMonth'] = data;
            debugPrint('✅ [Payslip] Selected latest payslip: $foundMonth/$foundYear (Net: ${data.netSalary})');
            break;
          }
        }
      } catch (e) {
        debugPrint('ℹ️ [Payslip] Month $testMonth/$testYear not available: $e');
      }

      testMonth--;
      if (testMonth < 1) {
        testMonth = 12;
        testYear--;
      }
    }

    if (!mounted) return;

    if (foundData != null) {
      setState(() {
        _selectedMonth = foundMonth;
        _selectedYear = foundYear;
        _payslip = foundData;
        _isLoading = false;
        _errorMessage = null;
      });
    } else {
      // If nothing found in past 12 months, fall back to current calendar month
      setState(() {
        _selectedMonth = currentMonth;
        _selectedYear = currentYear;
        _isLoading = false;
        _errorMessage =
            'Salary slip for ${_months[currentMonth - 1]} $currentYear has not been generated yet.';
      });
    }
  }

  Future<void> _fetchPayslip({bool forceRefresh = false}) async {
    final cacheKey = '$_selectedYear-$_selectedMonth';
    if (!forceRefresh && _payslipCache.containsKey(cacheKey)) {
      setState(() {
        _payslip = _payslipCache[cacheKey];
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final html = await ApiService().fetchPayslipHtml(
        month: _selectedMonth,
        year: _selectedYear,
      );

      if (!_isValidPayslipHtml(html)) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'Salary slip for ${_months[_selectedMonth - 1]} $_selectedYear has not been generated yet.';
          _payslip = null;
          _isLoading = false;
        });
        return;
      }

      final data = NativePayslipData.fromHtml(
        html,
        month: _selectedMonth,
        year: _selectedYear,
      );

      // Verify it parsed real salary data
      if (data.netSalary == '₹0.00' && data.grossSalary == '₹0.00' && data.empCode.isEmpty) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'Salary slip for ${_months[_selectedMonth - 1]} $_selectedYear has not been generated yet.';
          _payslip = null;
          _isLoading = false;
        });
        return;
      }

      _payslipCache[cacheKey] = data;
      if (!mounted) return;
      setState(() {
        _payslip = data;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e, stack) {
      debugPrint('❌ [Payslip] Error fetching payslip: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Salary slip for ${_months[_selectedMonth - 1]} $_selectedYear has not been generated yet.';
        _payslip = null;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AdaptiveAppBar(
        title: (!kIsWeb && Platform.isIOS)
            ? 'Payslip'
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Pay Slip',
                    style: GoogleFonts.poppins(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Assam Industrial Development Corporation',
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: Icon(
            (!kIsWeb && Platform.isIOS) ? CupertinoIcons.back : Icons.arrow_back_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : () => _fetchPayslip(forceRefresh: true),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
        onRefresh: () => _fetchPayslip(forceRefresh: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(AppDimensions.paddingMD.w, 18.h, AppDimensions.paddingMD.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dual Dropdown Selector: Month & Year (from 2025 onwards)
              _buildMonthYearSelectorCard(),
              SizedBox(height: 16.h),

              if (_isLoading) ...[
                SizedBox(
                  height: 280.h,
                  child: const Center(
                    child: CircularProgressIndicator.adaptive(),
                  ),
                ),
              ] else if (_errorMessage != null) ...[
                _buildNotGeneratedCard(),
              ] else if (_payslip != null) ...[
                // Official GMDA Pay Slip Document (Exact Match to Web Design)
                _buildOfficialPayslipDocument(user),
                SizedBox(height: 24.h),
              ],
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildMonthYearSelectorCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_rounded, color: AppColors.primary, size: 20.sp),
              SizedBox(width: 8.w),
              Text(
                'Select Month & Year',
                style: GoogleFonts.poppins(
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              // Month Selector
              Expanded(
                flex: 3,
                child: (!kIsWeb && Platform.isIOS)
                    ? _buildCupertinoSelectorField(
                        label: _months[_selectedMonth - 1],
                        fontWeight: FontWeight.w500,
                        onTap: () => _showCupertinoWheelPicker<int>(
                          title: 'Select Month',
                          items: _availableMonthIndices,
                          currentValue: _selectedMonth,
                          labelBuilder: (m) => _months[m - 1],
                          onSelected: (newMonth) {
                            if (newMonth != _selectedMonth) {
                              setState(() => _selectedMonth = newMonth);
                              _fetchPayslip();
                            }
                          },
                        ),
                      )
                    : Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _selectedMonth,
                            isExpanded: true,
                            icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                            items: _availableMonthIndices.map((monthIndex) {
                              return DropdownMenuItem<int>(
                                value: monthIndex,
                                child: Text(
                                  _months[monthIndex - 1],
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (newMonth) {
                              if (newMonth != null && newMonth != _selectedMonth) {
                                setState(() => _selectedMonth = newMonth);
                                _fetchPayslip();
                              }
                            },
                          ),
                        ),
                      ),
              ),
              SizedBox(width: 12.w),
              // Year Selector (2025 onwards)
              Expanded(
                flex: 2,
                child: (!kIsWeb && Platform.isIOS)
                    ? _buildCupertinoSelectorField(
                        label: '$_selectedYear',
                        fontWeight: FontWeight.w600,
                        onTap: () => _showCupertinoWheelPicker<int>(
                          title: 'Select Year',
                          items: _years,
                          currentValue: _selectedYear,
                          labelBuilder: (y) => '$y',
                          onSelected: (newYear) {
                            if (newYear != _selectedYear) {
                              setState(() {
                                _selectedYear = newYear;
                                final available = _availableMonthIndices;
                                if (!available.contains(_selectedMonth)) {
                                  _selectedMonth = available.isNotEmpty ? available.last : 1;
                                }
                              });
                              _fetchPayslip();
                            }
                          },
                        ),
                      )
                    : Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _selectedYear,
                            isExpanded: true,
                            icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                            items: _years.map((y) {
                              return DropdownMenuItem<int>(
                                value: y,
                                child: Text(
                                  '$y',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (newYear) {
                              if (newYear != null && newYear != _selectedYear) {
                                setState(() {
                                  _selectedYear = newYear;
                                  final available = _availableMonthIndices;
                                  if (!available.contains(_selectedMonth)) {
                                    _selectedMonth = available.isNotEmpty ? available.last : 1;
                                  }
                                });
                                _fetchPayslip();
                              }
                            },
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCupertinoSelectorField({
    required String label,
    required FontWeight fontWeight,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46.h,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 13.sp,
                  fontWeight: fontWeight,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Icon(
              CupertinoIcons.chevron_down,
              color: AppColors.primary,
              size: 16.sp,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCupertinoWheelPicker<T>({
    required String title,
    required List<T> items,
    required T currentValue,
    required String Function(T) labelBuilder,
    required ValueChanged<T> onSelected,
  }) async {
    if (items.isEmpty) return;
    int tempIndex = items.indexOf(currentValue);
    if (tempIndex < 0) tempIndex = 0;

    final scrollCtrl = FixedExtentScrollController(initialItem: tempIndex);

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (popupCtx) {
        return Container(
          height: 260.h,
          color: CupertinoColors.systemBackground.resolveFrom(popupCtx),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: CupertinoColors.separator,
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                        onPressed: () => Navigator.of(popupCtx).pop(),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.poppins(
                            fontSize: 14.sp,
                            color: CupertinoColors.systemGrey,
                          ),
                        ),
                      ),
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                        onPressed: () {
                          Navigator.of(popupCtx).pop();
                          onSelected(items[tempIndex]);
                        },
                        child: Text(
                          'Done',
                          style: GoogleFonts.poppins(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoPicker(
                    scrollController: scrollCtrl,
                    itemExtent: 38.h,
                    onSelectedItemChanged: (idx) {
                      tempIndex = idx;
                    },
                    children: items.map((item) {
                      return Center(
                        child: Text(
                          labelBuilder(item),
                          style: GoogleFonts.poppins(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    scrollCtrl.dispose();
  }

  Widget _buildOfficialPayslipDocument(AuthUser? user) {
    bool isInvalid(String? val) {
      if (val == null) return true;
      final trimmed = val.trim().toUpperCase();
      return trimmed.isEmpty ||
          trimmed == 'NA' ||
          trimmed == 'N/A' ||
          trimmed == '-' ||
          trimmed == 'NULL' ||
          trimmed == 'NOT FOUND' ||
          trimmed == 'UNDEFINED';
    }

    String resolve(String? payslipVal, String? profileVal, {String fallback = '—'}) {
      if (!isInvalid(payslipVal)) return payslipVal!.trim();
      if (!isInvalid(profileVal)) return profileVal!.trim();
      return fallback;
    }

    final code = resolve(_payslip?.empCode, user?.empCode);
    final name = resolve(_payslip?.empName, user?.name);
    final designation = resolve(_payslip?.designation, user?.designation);
    final department = resolve(_payslip?.department, user?.department);
    final bankAcNo = resolve(_payslip?.bankAcNo, user?.bankAcNo);
    final ifsc = resolve(_payslip?.ifscCode, user?.bankIfscNo);
    final pan = resolve(_payslip?.pan, user?.panNo);

    final gross = _payslip?.grossSalary ?? '₹0.00';
    final deductions = _payslip?.totalDeductions ?? '₹0.00';
    final net = _payslip?.netSalary ?? '₹0.00';
    final rawWords = _payslip?.amountInWords ?? '';
    final words = rawWords.isEmpty
        ? ''
        : rawWords.toLowerCase().replaceAllMapped(
            RegExp(r'\b[a-z]'),
            (match) => match.group(0)!.toUpperCase(),
          );
    final finYear = _payslip?.financialYear ??
        (_selectedMonth >= 4
            ? '$_selectedYear-${_selectedYear + 1}'
            : '${_selectedYear - 1}-$_selectedYear');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background Center Watermark
          Positioned.fill(
            child: Center(
              child: Transform.rotate(
                angle: -0.32,
                child: Opacity(
                  opacity: 0.05,
                  child: Image.asset(
                    'assets/images/aidc_logo.png',
                    width: 240.r,
                    height: 240.r,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),

          // Main Official Payslip Content
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── 1. Header Section ─────────────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Center(
                      child: Image.asset(
                        'assets/images/aidc_logo.png',
                        width: 60.r,
                        height: 60.r,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Container(
                          width: 60.r,
                          height: 60.r,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Icon(Icons.business_rounded,
                              color: const Color(0xFF2C3E50), size: 30.sp),
                        ),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Assam Industrial Development Corporation Limited (AIDC)',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2C3E50),
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '(A Government of Assam Undertaking)',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF475569),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'R. G. Baruah Road | Guwahati - 781024 | Assam | INDIA',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 8.5.sp,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),

                // Top Dark Navy Divider Line
                Container(
                  height: 2.h,
                  color: const Color(0xFF2C3E50),
                  margin: EdgeInsets.only(top: 12.h, bottom: 8.h),
                ),

                // ─── Payslip Title & Financial Year (Single Line Guaranteed) ───────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'PAY SLIP FOR ${_months[_selectedMonth - 1].toUpperCase()}, $_selectedYear',
                          maxLines: 1,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      'FY: $finYear',
                      style: GoogleFonts.poppins(
                        fontSize: 9.5.sp,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),

                // ─── 2. Employee Details & QR Code (Exact Match to Web PDF) ───────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _singleInfoRow('Emp Code:', code),
                          _singleInfoRow('Name:', name),
                          _singleInfoRow('Designation:', designation),
                          _singleInfoRow('Department:', department),
                          _singleInfoRow('Bank A/C No.:', bankAcNo),
                          _singleInfoRow('IFSC Code:', ifsc),
                          _singleInfoRow('PAN:', pan),
                        ],
                      ),
                    ),
                    if (code.isNotEmpty && code != '—') ...[
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.all(4.r),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: QrImageView(
                          data: 'https://aidchrmis.in/finance/public/final-pay-slip-qr/$code',
                          version: QrVersions.auto,
                          size: 68.r,
                          gapless: false,
                        ),
                      ),
                    ],
                  ],
                ),

                // Solid Divider Line under Employee Info (exact as in PDF)
                Container(
                  height: 1.5.h,
                  color: const Color(0xFF0F172A),
                  margin: EdgeInsets.only(top: 10.h, bottom: 14.h),
                ),

                // ─── 3. Claims Section (Full Width, PDF Exact) ───────
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.only(bottom: 4.h),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFF20B2AA), width: 1.5),
                    ),
                  ),
                  child: Text(
                    'Claims',
                    style: GoogleFonts.poppins(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
                SizedBox(height: 6.h),

                // Claims List
                if (_payslip != null && _payslip!.earnings.isNotEmpty)
                  ..._payslip!.earnings.map((e) => _itemRow(e.name, e.amount))
                else
                  _itemRow('Earnings & Allowances', gross),

                // Total Earnings Bar
                Container(
                  padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0xFFCBD5E1), width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Earnings:',
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        gross,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),

                // ─── 4. Deductions Section (Full Width, PDF Exact) ───
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.only(bottom: 4.h),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFF20B2AA), width: 1.5),
                    ),
                  ),
                  child: Text(
                    'Deductions',
                    style: GoogleFonts.poppins(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
                SizedBox(height: 6.h),

                // Deductions List
                if (_payslip != null && _payslip!.deductions.isNotEmpty)
                  ..._payslip!.deductions.map((d) => _itemRow(d.name, d.amount))
                else
                  _itemRow('Statutory & Other Deductions', deductions),

                // Total Deductions Bar
                Container(
                  padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0xFFCBD5E1), width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Deductions:',
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        deductions,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),

                // ─── 5. NET PAY Box (PDF Exact) ──────────────────────
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
                  decoration: const BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(
                        color: Color(0xFF0F172A),
                        width: 2.2,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'NET PAY',
                        style: GoogleFonts.poppins(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        net,
                        style: GoogleFonts.poppins(
                          fontSize: 18.5.sp,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10.h),

                // ─── 6. Amount in Words (PDF Exact) ──────────────────
                if (words.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4.h),
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'Amount in words: ',
                            style: GoogleFonts.poppins(
                              fontSize: 10.5.sp,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          TextSpan(
                            text: words.toLowerCase().startsWith('rupees') ? words : 'Rupees $words',
                            style: GoogleFonts.poppins(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // ─── 7. Statutory Computer Generated Note ─────────
                Padding(
                  padding: EdgeInsets.only(top: 14.h, bottom: 4.h),
                  child: Center(
                    child: Text(
                      '——— This is a computer generated payslip and does not require a signature ———',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5.sp,
                        color: const Color(0xFF64748B),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _singleInfoRow(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 5.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105.w,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF334155),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 10.sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemRow(String name, String amount) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              name,
              style: GoogleFonts.poppins(
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF334155),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            amount,
            style: GoogleFonts.poppins(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotGeneratedCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowColor, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: const BoxDecoration(
              color: AppColors.primarySurface,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.event_busy_rounded, size: 40.sp, color: AppColors.primary),
          ),
          SizedBox(height: 14.h),
          Text(
            'Salary Slip Not Generated',
            style: GoogleFonts.poppins(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Salary slip for ${_months[_selectedMonth - 1]} $_selectedYear has not been processed or finalized yet by Finance.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12.5.sp,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Tip: Select a different month or year from the dropdown above',
              style: GoogleFonts.poppins(
                fontSize: 11.5.sp,
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
