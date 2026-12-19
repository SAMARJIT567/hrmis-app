// ============================================================
// 📁 lib/features/profile/screens/edit_address_screen.dart
// ============================================================
// Allows employees to update their Present and Permanent address.
// Updates backend database & syncs with app in real-time.
// ============================================================

import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/helpers.dart';
import '../../../shared/widgets/adaptive_app_bar.dart';
import '../../auth/providers/auth_provider.dart';

class EditAddressScreen extends StatefulWidget {
  const EditAddressScreen({super.key});

  @override
  State<EditAddressScreen> createState() => _EditAddressScreenState();
}

class _EditAddressScreenState extends State<EditAddressScreen> {
  final _formKey = GlobalKey<FormState>();

  // Present Address Controllers
  late final TextEditingController _present1Ctrl;
  late final TextEditingController _present2Ctrl;
  late final TextEditingController _presentLandmarkCtrl;
  late final TextEditingController _presentPsCtrl;
  late final TextEditingController _presentPoCtrl;
  late final TextEditingController _presentCityCtrl;
  late final TextEditingController _presentDistrictCtrl;
  late final TextEditingController _presentStateCtrl;
  late final TextEditingController _presentPinCtrl;

  // Permanent Address Controllers
  late final TextEditingController _permanent1Ctrl;
  late final TextEditingController _permanent2Ctrl;
  late final TextEditingController _permanent3Ctrl;
  late final TextEditingController _permanentLandmarkCtrl;
  late final TextEditingController _permanentPsCtrl;
  late final TextEditingController _permanentPoCtrl;
  late final TextEditingController _permanentCityCtrl;
  late final TextEditingController _permanentDistrictCtrl;
  late final TextEditingController _permanentStateCtrl;
  late final TextEditingController _permanentPinCtrl;

  bool _sameAsPresent = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;

    _present1Ctrl = TextEditingController(text: user?.presentAddress1 ?? '');
    _present2Ctrl = TextEditingController(text: user?.presentAddress2 ?? '');
    _presentLandmarkCtrl = TextEditingController(text: user?.presentLandmark ?? '');
    _presentPsCtrl = TextEditingController(text: user?.presentPs ?? '');
    _presentPoCtrl = TextEditingController(text: user?.presentPo ?? '');
    _presentCityCtrl = TextEditingController(text: user?.presentCity ?? '');
    _presentDistrictCtrl = TextEditingController(text: user?.presentDistrict ?? '');
    _presentStateCtrl = TextEditingController(text: user?.presentState ?? '');
    _presentPinCtrl = TextEditingController(text: user?.presentPin ?? '');

    _permanent1Ctrl = TextEditingController(text: user?.permanentAddress1 ?? '');
    _permanent2Ctrl = TextEditingController(text: user?.permanentAddress2 ?? '');
    _permanent3Ctrl = TextEditingController(text: user?.permanentAddress3 ?? '');
    _permanentLandmarkCtrl = TextEditingController(text: user?.permanentLandmark ?? '');
    _permanentPsCtrl = TextEditingController(text: user?.permanentPs ?? '');
    _permanentPoCtrl = TextEditingController(text: user?.permanentPo ?? '');
    _permanentCityCtrl = TextEditingController(text: user?.permanentCity ?? '');
    _permanentDistrictCtrl = TextEditingController(text: user?.permanentDistrict ?? '');
    _permanentStateCtrl = TextEditingController(text: user?.permanentState ?? '');
    _permanentPinCtrl = TextEditingController(text: user?.permanentPin ?? '');

    // Check if both addresses are identical
    if (_present1Ctrl.text.isNotEmpty &&
        _present1Ctrl.text == _permanent1Ctrl.text &&
        _presentCityCtrl.text == _permanentCityCtrl.text &&
        _presentPinCtrl.text == _permanentPinCtrl.text) {
      _sameAsPresent = true;
    }
  }

  @override
  void dispose() {
    _present1Ctrl.dispose();
    _present2Ctrl.dispose();
    _presentLandmarkCtrl.dispose();
    _presentPsCtrl.dispose();
    _presentPoCtrl.dispose();
    _presentCityCtrl.dispose();
    _presentDistrictCtrl.dispose();
    _presentStateCtrl.dispose();
    _presentPinCtrl.dispose();

    _permanent1Ctrl.dispose();
    _permanent2Ctrl.dispose();
    _permanent3Ctrl.dispose();
    _permanentLandmarkCtrl.dispose();
    _permanentPsCtrl.dispose();
    _permanentPoCtrl.dispose();
    _permanentCityCtrl.dispose();
    _permanentDistrictCtrl.dispose();
    _permanentStateCtrl.dispose();
    _permanentPinCtrl.dispose();
    super.dispose();
  }

  void _syncPermanentFromPresent() {
    _permanent1Ctrl.text = _present1Ctrl.text;
    _permanent2Ctrl.text = _present2Ctrl.text;
    _permanentLandmarkCtrl.text = _presentLandmarkCtrl.text;
    _permanentPsCtrl.text = _presentPsCtrl.text;
    _permanentPoCtrl.text = _presentPoCtrl.text;
    _permanentCityCtrl.text = _presentCityCtrl.text;
    _permanentDistrictCtrl.text = _presentDistrictCtrl.text;
    _permanentStateCtrl.text = _presentStateCtrl.text;
    _permanentPinCtrl.text = _presentPinCtrl.text;
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      AppHelpers.showError(context, 'Please fill in all mandatory address fields marked with *');
      return;
    }

    if (_sameAsPresent) {
      _syncPermanentFromPresent();
    }

    setState(() => _isSubmitting = true);

    final payload = {
      'present_address_1': _present1Ctrl.text.trim(),
      'present_address_2': _present2Ctrl.text.trim(),
      'present_address_landmark': _presentLandmarkCtrl.text.trim(),
      'present_ps': _presentPsCtrl.text.trim(),
      'present_po': _presentPoCtrl.text.trim(),
      'present_city': _presentCityCtrl.text.trim(),
      'present_district': _presentDistrictCtrl.text.trim(),
      'present_state': _presentStateCtrl.text.trim(),
      'present_pin': _presentPinCtrl.text.trim(),

      'permanent_address_1': _permanent1Ctrl.text.trim(),
      'permanent_address_2': _permanent2Ctrl.text.trim(),
      'permanent_address_3': _permanent3Ctrl.text.trim(),
      'permanent_address_landmark': _permanentLandmarkCtrl.text.trim(),
      'permanent_ps': _permanentPsCtrl.text.trim(),
      'permanent_po': _permanentPoCtrl.text.trim(),
      'permanent_city': _permanentCityCtrl.text.trim(),
      'permanent_district': _permanentDistrictCtrl.text.trim(),
      'permanent_state': _permanentStateCtrl.text.trim(),
      'permanent_pin': _permanentPinCtrl.text.trim(),
    };

    final authProvider = context.read<AuthProvider>();
    bool success = false;
    try {
      success = await authProvider.updateAddress(payload);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }

    if (!mounted) return;

    if (success) {
      AppHelpers.showSuccess(context, 'Address updated successfully!');
      Navigator.pop(context);
    } else {
      AppHelpers.showError(context, authProvider.errorMessage ?? 'Failed to update address. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AdaptiveAppBar(
        title: Text(
          'Edit Address',
          style: GoogleFonts.poppins(
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            height: 48.h,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _handleSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? SizedBox(
                      width: 20.w,
                      height: 20.h,
                      child: (!kIsWeb && Platform.isIOS)
                          ? const CupertinoActivityIndicator(color: Colors.white)
                          : const CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                    )
                  : Text(
                      'Save Address',
                      style: GoogleFonts.poppins(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Present Address Section
              _buildSectionCard(
                title: 'Present Address',
                subtitle: 'Your current residence details',
                icon: Icons.location_on_rounded,
                iconColor: AppColors.primary,
                children: [
                  _buildTextField(
                    label: 'Address Line 1',
                    controller: _present1Ctrl,
                    isRequired: true,
                    hint: 'House / Flat no, Building, Street',
                  ),
                  _buildTextField(
                    label: 'Address Line 2',
                    controller: _present2Ctrl,
                    hint: 'Area, Locality, Road',
                  ),
                  _buildTextField(
                    label: 'Landmark',
                    controller: _presentLandmarkCtrl,
                    hint: 'Near temple, school, hospital etc.',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'Police Station',
                          controller: _presentPsCtrl,
                          hint: 'Police Station',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _buildTextField(
                          label: 'Post Office',
                          controller: _presentPoCtrl,
                          hint: 'Post Office',
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'City / Town',
                          controller: _presentCityCtrl,
                          isRequired: true,
                          hint: 'Guwahati, Dispur etc.',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _buildTextField(
                          label: 'District',
                          controller: _presentDistrictCtrl,
                          isRequired: true,
                          hint: 'Kamrup Metro etc.',
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'State',
                          controller: _presentStateCtrl,
                          isRequired: true,
                          hint: 'Assam',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _buildTextField(
                          label: 'Pincode',
                          controller: _presentPinCtrl,
                          isRequired: true,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          maxLength: 6,
                          hint: '6-digit PIN',
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return 'PIN required';
                            if (val.trim().length != 6 || int.tryParse(val.trim()) == null) {
                              return 'Must be 6 digits';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 16.h),

              // Same as Present Checkbox
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: _sameAsPresent ? AppColors.primary.withValues(alpha: 0.5) : AppColors.border,
                  ),
                ),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 12.w),
                  value: _sameAsPresent,
                  onChanged: (val) {
                    setState(() {
                      _sameAsPresent = val ?? false;
                      if (_sameAsPresent) {
                        _syncPermanentFromPresent();
                      }
                    });
                  },
                  activeColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                  title: Text(
                    'Permanent address is same as present address',
                    style: GoogleFonts.poppins(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Check this to automatically copy present address to permanent address',
                    style: GoogleFonts.poppins(
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // Permanent Address Section (collapsible / disabled when same)
              if (!_sameAsPresent)
                _buildSectionCard(
                  title: 'Permanent Address',
                  subtitle: 'Your permanent home / native details',
                  icon: Icons.home_rounded,
                  iconColor: const Color(0xFF0D9488),
                  children: [
                    _buildTextField(
                      label: 'Address Line 1',
                      controller: _permanent1Ctrl,
                      isRequired: true,
                      hint: 'House / Flat no, Village, Street',
                    ),
                    _buildTextField(
                      label: 'Address Line 2',
                      controller: _permanent2Ctrl,
                      hint: 'Area, Locality',
                    ),
                    _buildTextField(
                      label: 'Address Line 3',
                      controller: _permanent3Ctrl,
                      hint: 'Additional details (optional)',
                    ),
                    _buildTextField(
                      label: 'Landmark',
                      controller: _permanentLandmarkCtrl,
                      hint: 'Near landmark',
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Police Station',
                            controller: _permanentPsCtrl,
                            hint: 'Police Station',
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: _buildTextField(
                            label: 'Post Office',
                            controller: _permanentPoCtrl,
                            hint: 'Post Office',
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'City / Town',
                            controller: _permanentCityCtrl,
                            isRequired: true,
                            hint: 'City / Town / Village',
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: _buildTextField(
                            label: 'District',
                            controller: _permanentDistrictCtrl,
                            isRequired: true,
                            hint: 'District',
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'State',
                            controller: _permanentStateCtrl,
                            isRequired: true,
                            hint: 'State',
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: _buildTextField(
                            label: 'Pincode',
                            controller: _permanentPinCtrl,
                            isRequired: true,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            maxLength: 6,
                            hint: '6-digit PIN',
                            validator: (val) {
                              if (_sameAsPresent) return null;
                              if (val == null || val.trim().isEmpty) return 'PIN required';
                              if (val.trim().length != 6 || int.tryParse(val.trim()) == null) {
                                return 'Must be 6 digits';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(icon, color: iconColor, size: 20.sp),
              ),
              SizedBox(width: 10.w),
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
                      subtitle,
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
          SizedBox(height: 14.h),
          const Divider(height: 1, color: AppColors.border),
          SizedBox(height: 14.h),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
    bool isRequired = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction? textInputAction = TextInputAction.next,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (isRequired)
                Text(
                  ' *',
                  style: GoogleFonts.poppins(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
            ],
          ),
          SizedBox(height: 6.h),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            maxLength: maxLength,
            style: GoogleFonts.poppins(
              fontSize: 13.sp,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              counterText: maxLength != null ? '' : null,
              hintText: hint,
              hintStyle: GoogleFonts.poppins(
                fontSize: 12.sp,
                color: AppColors.textTertiary,
              ),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: AppColors.error),
              ),
            ),
            validator: validator ??
                (isRequired
                    ? (val) {
                        if (val == null || val.trim().isEmpty) {
                          return '$label is required';
                        }
                        return null;
                      }
                    : null),
          ),
        ],
      ),
    );
  }
}

