// ============================================================
// 📁 lib/features/profile/screens/address_screen.dart
// ============================================================
// Displays Present, Permanent, and Correspondence Addresses
// along with the employee's latest P&A Address Change Request.
// ============================================================

import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/adaptive_app_bar.dart';
import '../../auth/providers/auth_provider.dart';
import 'edit_address_screen.dart';

class AddressScreen extends StatefulWidget {
  final AuthUser? user;

  const AddressScreen({super.key, this.user});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAddressData();
    });
  }

  Future<void> _refreshAddressData() async {
    final auth = context.read<AuthProvider>();
    await Future.wait([
      auth.fetchProfile(silent: true),
      auth.fetchAddressChangeRequests(),
    ]);
  }

  Future<void> _openRequestScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditAddressScreen()),
    );
    if (mounted) {
      await _refreshAddressData();
    }
  }

  String _formatDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('dd-MM-yyyy hh:mm a').format(dt);
    } catch (_) {
      return raw;
    }
  }

  bool _hasAnyValue(List<String?> values) {
    return values.any((v) => v != null && v.trim().isNotEmpty && v.trim() != 'NULL');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser ?? widget.user;
    final latestReq = auth.latestAddressRequest;
    final isPendingReq = latestReq?['status']?.toString() == 'Pending';

    final hasPresent = _hasAnyValue([
      user?.presentAddress1,
      user?.presentAddress2,
      user?.presentLandmark,
      user?.presentPs,
      user?.presentPo,
      user?.presentCity,
      user?.presentDistrict,
      user?.presentState,
      user?.presentPin,
    ]);

    final hasPermanent = _hasAnyValue([
      user?.permanentAddress1,
      user?.permanentAddress2,
      user?.permanentAddress3,
      user?.permanentLandmark,
      user?.permanentPs,
      user?.permanentPo,
      user?.permanentCity,
      user?.permanentDistrict,
      user?.permanentState,
      user?.permanentPin,
    ]);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AdaptiveAppBar(
        title: Text(
          'Address Specifications',
          style: GoogleFonts.poppins(
            fontSize: 17.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        actions: [
          if (!isPendingReq)
            if (!kIsWeb && Platform.isIOS)
              CupertinoButton(
                padding: EdgeInsets.only(right: 12.w),
                onPressed: _openRequestScreen,
                child: Text(
                  'Request',
                  style: GoogleFonts.poppins(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              )
            else
              Padding(
                padding: EdgeInsets.only(right: 14.w),
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _openRequestScreen,
                      borderRadius: BorderRadius.circular(8.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: AppColors.primarySurface,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_location_alt_rounded, color: AppColors.primary, size: 14.sp),
                            SizedBox(width: 4.w),
                            Text(
                              'Request Change',
                              style: GoogleFonts.poppins(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refreshAddressData,
          color: AppColors.primary,
          backgroundColor: Colors.white,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (latestReq != null) ...[
                  _buildLatestRequestBanner(latestReq),
                  SizedBox(height: 16.h),
                ],

                // Present Address Card
                _buildAddressSection(
                  title: 'Present Address',
                  badgeText: 'Current Residence',
                  icon: Icons.location_on_rounded,
                  iconColor: AppColors.primary,
                  hasData: hasPresent,
                  children: [
                    _buildAddressRow('Address Line 1', user?.presentAddress1),
                    _buildAddressRow('Address Line 2', user?.presentAddress2),
                    _buildAddressRow('Landmark', user?.presentLandmark),
                    _buildAddressRow('Police Station', user?.presentPs),
                    _buildAddressRow('Post Office', user?.presentPo),
                    _buildAddressRow('City / Town', user?.presentCity),
                    _buildAddressRow('District', user?.presentDistrict),
                    _buildAddressRow('State', user?.presentState),
                    _buildAddressRow('PIN Code', user?.presentPin),
                  ],
                ),
                SizedBox(height: 20.h),

                // Permanent Address Card
                _buildAddressSection(
                  title: 'Permanent Address',
                  badgeText: 'Permanent Record',
                  icon: Icons.home_work_rounded,
                  iconColor: AppColors.secondary,
                  hasData: hasPermanent,
                  children: [
                    _buildAddressRow('Address Line 1', user?.permanentAddress1),
                    _buildAddressRow('Address Line 2', user?.permanentAddress2),
                    _buildAddressRow('Address Line 3', user?.permanentAddress3),
                    _buildAddressRow('Landmark', user?.permanentLandmark),
                    _buildAddressRow('Police Station', user?.permanentPs),
                    _buildAddressRow('Post Office', user?.permanentPo),
                    _buildAddressRow('City / Town', user?.permanentCity),
                    _buildAddressRow('District', user?.permanentDistrict),
                    _buildAddressRow('State', user?.permanentState),
                    _buildAddressRow('PIN Code', user?.permanentPin),
                  ],
                ),

                SizedBox(height: 30.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLatestRequestBanner(Map<String, dynamic> req) {
    final status = req['status']?.toString() ?? 'Pending';
    final typeLabel = req['request_type_label']?.toString() ?? 'Address';
    final reviewerName = req['reviewer_name']?.toString();
    final reviewRemarks = req['review_remarks']?.toString();
    final createdAt = _formatDateTime(req['created_at']?.toString());
    final reviewedAt = _formatDateTime(req['reviewed_at']?.toString());

    final Color bg;
    final Color fg;
    final Color border;
    final IconData icon;
    if (status == 'Approved') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF166534);
      border = const Color(0xFF86EFAC);
      icon = Icons.check_circle_rounded;
    } else if (status == 'Rejected') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFF991B1B);
      border = const Color(0xFFFCA5A5);
      icon = Icons.cancel_rounded;
    } else {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFF92400E);
      border = const Color(0xFFFCD34D);
      icon = Icons.hourglass_top_rounded;
    }

    final String titleText;
    final String? details;
    if (status == 'Approved') {
      titleText = 'Address Change Approved';
      details = null;
    } else if (status == 'Pending') {
      titleText = 'Latest Address Change Request — $typeLabel ($status)';
      details = 'Submitted${createdAt.isNotEmpty ? ' on $createdAt' : ''} — Awaiting approval from P&A Department. You can submit a new request once this request is approved or rejected.';
    } else {
      titleText = 'Latest Address Change Request — $typeLabel ($status)';
      final byPart = (reviewerName != null && reviewerName.isNotEmpty) ? reviewerName : 'P&A Department';
      final onPart = reviewedAt.isNotEmpty ? ' on $reviewedAt' : '';
      final remarksPart = (reviewRemarks != null && reviewRemarks.trim().isNotEmpty)
          ? '\nRemarks: ${reviewRemarks.trim()}'
          : '';
      details = '$status by $byPart$onPart.$remarksPart';
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: details == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleText,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                if (details != null) ...[
                  SizedBox(height: 4.h),
                  Text(
                    details,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5.sp,
                      color: fg,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressSection({
    required String title,
    required String badgeText,
    required IconData icon,
    required Color iconColor,
    required bool hasData,
    required List<Widget> children,
  }) {
    final visibleChildren = children.where((w) => w is! SizedBox).toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 12.h),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(icon, color: iconColor, size: 22.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        badgeText,
                        style: GoogleFonts.poppins(
                          fontSize: 11.sp,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          if (!hasData || visibleChildren.isEmpty)
            Padding(
              padding: EdgeInsets.all(24.r),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 28.sp, color: AppColors.textTertiary),
                    SizedBox(height: 8.h),
                    Text(
                      'No address records available in database',
                      style: GoogleFonts.poppins(
                        fontSize: 12.sp,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: EdgeInsets.all(16.r),
              child: Column(children: visibleChildren),
            ),
        ],
      ),
    );
  }

  Widget _buildAddressRow(String label, String? value) {
    if (value == null || value.trim().isEmpty || value.trim() == 'NULL') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110.w,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12.sp,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              value.trim(),
              style: GoogleFonts.poppins(
                fontSize: 13.sp,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
