// ============================================================
// 📁 lib/features/profile/screens/address_screen.dart
// ============================================================
// Displays user's Present & Permanent Address from database
// Read-only: User can only view, cannot edit
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import 'edit_address_screen.dart';

import 'package:provider/provider.dart';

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
      context.read<AuthProvider>().fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser ?? widget.user;

    final hasPresent = (user?.presentAddress1?.trim().isNotEmpty == true) ||
        (user?.presentAddress2?.trim().isNotEmpty == true) ||
        (user?.presentCity?.trim().isNotEmpty == true) ||
        (user?.presentDistrict?.trim().isNotEmpty == true) ||
        (user?.presentState?.trim().isNotEmpty == true) ||
        (user?.presentPin?.trim().isNotEmpty == true);

    final hasPermanent = (user?.permanentAddress1?.trim().isNotEmpty == true) ||
        (user?.permanentAddress2?.trim().isNotEmpty == true) ||
        (user?.permanentAddress3?.trim().isNotEmpty == true) ||
        (user?.permanentCity?.trim().isNotEmpty == true) ||
        (user?.permanentDistrict?.trim().isNotEmpty == true) ||
        (user?.permanentState?.trim().isNotEmpty == true) ||
        (user?.permanentPin?.trim().isNotEmpty == true);

    // Fallback: If one is missing, fallback to the available address
    final showPresent = hasPresent || hasPermanent;
    final showPermanent = hasPermanent || hasPresent;

    final effectivePresent1 = hasPresent ? user?.presentAddress1 : user?.permanentAddress1;
    final effectivePresent2 = hasPresent ? user?.presentAddress2 : user?.permanentAddress2;
    final effectivePresentLandmark = hasPresent ? user?.presentLandmark : user?.permanentLandmark;
    final effectivePresentPs = hasPresent ? user?.presentPs : user?.permanentPs;
    final effectivePresentPo = hasPresent ? user?.presentPo : user?.permanentPo;
    final effectivePresentCity = hasPresent ? user?.presentCity : user?.permanentCity;
    final effectivePresentDistrict = hasPresent ? user?.presentDistrict : user?.permanentDistrict;
    final effectivePresentState = hasPresent ? user?.presentState : user?.permanentState;
    final effectivePresentPin = hasPresent ? user?.presentPin : user?.permanentPin;

    final effectivePermanent1 = hasPermanent ? user?.permanentAddress1 : user?.presentAddress1;
    final effectivePermanent2 = hasPermanent ? user?.permanentAddress2 : user?.presentAddress2;
    final effectivePermanent3 = hasPermanent ? user?.permanentAddress3 : null;
    final effectivePermanentLandmark = hasPermanent ? user?.permanentLandmark : user?.presentLandmark;
    final effectivePermanentPs = hasPermanent ? user?.permanentPs : user?.presentPs;
    final effectivePermanentPo = hasPermanent ? user?.permanentPo : user?.presentPo;
    final effectivePermanentCity = hasPermanent ? user?.permanentCity : user?.presentCity;
    final effectivePermanentDistrict = hasPermanent ? user?.permanentDistrict : user?.presentDistrict;
    final effectivePermanentState = hasPermanent ? user?.permanentState : user?.presentState;
    final effectivePermanentPin = hasPermanent ? user?.permanentPin : user?.presentPin;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Address Details',
          style: GoogleFonts.poppins(
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primary, size: 20.sp),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 14.w),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const EditAddressScreen()),
                    );
                  },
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
                          'Change Address',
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
      body: RefreshIndicator(
        onRefresh: () => context.read<AuthProvider>().fetchProfile(),
        color: AppColors.primary,
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Present Address Card
              _buildAddressSection(
                title: 'Present Address',
                badgeText: 'Current Residence',
                icon: Icons.location_on_rounded,
                iconColor: AppColors.primary,
                hasData: showPresent,
                children: [
                  _buildAddressRow('Address Line 1', effectivePresent1),
                  _buildAddressRow('Address Line 2', effectivePresent2),
                  _buildAddressRow('Landmark', effectivePresentLandmark),
                  _buildAddressRow('Police Station', effectivePresentPs),
                  _buildAddressRow('Post Office', effectivePresentPo),
                  _buildAddressRow('City / Town', effectivePresentCity),
                  _buildAddressRow('District', effectivePresentDistrict),
                  _buildAddressRow('State', effectivePresentState),
                  _buildAddressRow('PIN Code', effectivePresentPin),
                ],
              ),
              SizedBox(height: 20.h),

              // Permanent Address Card
              _buildAddressSection(
                title: 'Permanent Address',
                badgeText: 'Permanent Record',
                icon: Icons.home_work_rounded,
                iconColor: AppColors.secondary,
                hasData: showPermanent,
                children: [
                  _buildAddressRow('Address Line 1', effectivePermanent1),
                  _buildAddressRow('Address Line 2', effectivePermanent2),
                  _buildAddressRow('Address Line 3', effectivePermanent3),
                  _buildAddressRow('Landmark', effectivePermanentLandmark),
                  _buildAddressRow('Police Station', effectivePermanentPs),
                  _buildAddressRow('Post Office', effectivePermanentPo),
                  _buildAddressRow('City / Town', effectivePermanentCity),
                  _buildAddressRow('District', effectivePermanentDistrict),
                  _buildAddressRow('State', effectivePermanentState),
                  _buildAddressRow('PIN Code', effectivePermanentPin),
                ],
              ),
              SizedBox(height: 30.h),
            ],
          ),
        ),
      ),
    );
  }

  void _showContactAdminDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        elevation: 0,
        backgroundColor: Colors.white,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60.r,
                height: 60.r,
                decoration: const BoxDecoration(
                  color: AppColors.primarySurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.admin_panel_settings_rounded,
                  color: AppColors.primary,
                  size: 32.sp,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Contact Administrator',
                style: GoogleFonts.poppins(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10.h),
              Text(
                'Address details are part of your official service records and can only be updated by the administration.',
                style: GoogleFonts.poppins(
                  fontSize: 12.5.sp,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16.h),
              Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'Please contact your HR Department or System Administrator with valid address proof to update your records.',
                        style: GoogleFonts.poppins(
                          fontSize: 11.sp,
                          color: AppColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Understood',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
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
    // Filter non-null widgets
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
          // Header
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

          // Content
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
