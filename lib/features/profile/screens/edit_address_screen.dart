// ============================================================
// 📁 lib/features/profile/screens/edit_address_screen.dart
// ============================================================
// Web-parity P&A Approval-based Address Change Request screen.
// Supports Present, Permanent, and Both + same_as_present + remarks.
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

  String _requestType = 'present'; // 'present' | 'permanent' | 'both'
  bool _sameAsPresent = false;
  bool _isSubmitting = false;
  bool _isUpdatingPending = false;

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

  // Optional Remarks Controller
  late final TextEditingController _remarksCtrl;

  bool get _includePresent => _requestType == 'present' || _requestType == 'both';
  bool get _includePermanent => _requestType == 'permanent' || _requestType == 'both';

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    final latestReq = auth.latestAddressRequest;
    final isPending = latestReq != null && latestReq['status']?.toString() == 'Pending';
    _isUpdatingPending = isPending;

    if (isPending) {
      final reqType = latestReq['request_type']?.toString() ?? 'present';
      if (reqType == 'present' || reqType == 'permanent' || reqType == 'both') {
        _requestType = reqType;
      }
      _sameAsPresent = latestReq['same_as_present'] == true;
    }

    final pendingPresent = isPending && latestReq['present_address'] is Map
        ? Map<String, dynamic>.from(latestReq['present_address'] as Map)
        : null;
    final pendingPerm = isPending && latestReq['permanent_address'] is Map
        ? Map<String, dynamic>.from(latestReq['permanent_address'] as Map)
        : null;

    String pickPresent(String key, String? fallback) =>
        (pendingPresent?[key]?.toString().trim().isNotEmpty == true)
            ? pendingPresent![key].toString()
            : (fallback ?? '');

    String pickPerm(String key, String? fallback) =>
        (pendingPerm?[key]?.toString().trim().isNotEmpty == true)
            ? pendingPerm![key].toString()
            : (fallback ?? '');

    _present1Ctrl = TextEditingController(text: pickPresent('address_1', user?.presentAddress1));
    _present2Ctrl = TextEditingController(text: pickPresent('address_2', user?.presentAddress2));
    _presentLandmarkCtrl = TextEditingController(text: pickPresent('landmark', user?.presentLandmark));
    _presentPsCtrl = TextEditingController(text: pickPresent('ps', user?.presentPs));
    _presentPoCtrl = TextEditingController(text: pickPresent('po', user?.presentPo));
    _presentCityCtrl = TextEditingController(text: pickPresent('city', user?.presentCity));
    _presentDistrictCtrl = TextEditingController(text: pickPresent('district', user?.presentDistrict));
    _presentStateCtrl = TextEditingController(text: pickPresent('state', user?.presentState));
    _presentPinCtrl = TextEditingController(text: pickPresent('pin', user?.presentPin));

    _permanent1Ctrl = TextEditingController(text: pickPerm('address_1', user?.permanentAddress1));
    _permanent2Ctrl = TextEditingController(text: pickPerm('address_2', user?.permanentAddress2));
    _permanent3Ctrl = TextEditingController(text: pickPerm('address_3', user?.permanentAddress3));
    _permanentLandmarkCtrl = TextEditingController(text: pickPerm('landmark', user?.permanentLandmark));
    _permanentPsCtrl = TextEditingController(text: pickPerm('ps', user?.permanentPs));
    _permanentPoCtrl = TextEditingController(text: pickPerm('po', user?.permanentPo));
    _permanentCityCtrl = TextEditingController(text: pickPerm('city', user?.permanentCity));
    _permanentDistrictCtrl = TextEditingController(text: pickPerm('district', user?.permanentDistrict));
    _permanentStateCtrl = TextEditingController(text: pickPerm('state', user?.permanentState));
    _permanentPinCtrl = TextEditingController(text: pickPerm('pin', user?.permanentPin));

    _remarksCtrl = TextEditingController(
      text: isPending ? (latestReq['remarks']?.toString() ?? '') : '',
    );

    if (_includePermanent && _sameAsPresent) {
      _syncPermanentFromPresent();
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

    _remarksCtrl.dispose();
    super.dispose();
  }

  void _syncPermanentFromPresent() {
    if (_requestType == 'permanent') {
      final user = context.read<AuthProvider>().currentUser;
      _permanent1Ctrl.text = user?.presentAddress1 ?? '';
      _permanent2Ctrl.text = user?.presentAddress2 ?? '';
      _permanent3Ctrl.text = '';
      _permanentLandmarkCtrl.text = user?.presentLandmark ?? '';
      _permanentPsCtrl.text = user?.presentPs ?? '';
      _permanentPoCtrl.text = user?.presentPo ?? '';
      _permanentCityCtrl.text = user?.presentCity ?? '';
      _permanentDistrictCtrl.text = user?.presentDistrict ?? '';
      _permanentStateCtrl.text = user?.presentState ?? '';
      _permanentPinCtrl.text = user?.presentPin ?? '';
    } else {
      _permanent1Ctrl.text = _present1Ctrl.text;
      _permanent2Ctrl.text = _present2Ctrl.text;
      _permanent3Ctrl.text = '';
      _permanentLandmarkCtrl.text = _presentLandmarkCtrl.text;
      _permanentPsCtrl.text = _presentPsCtrl.text;
      _permanentPoCtrl.text = _presentPoCtrl.text;
      _permanentCityCtrl.text = _presentCityCtrl.text;
      _permanentDistrictCtrl.text = _presentDistrictCtrl.text;
      _permanentStateCtrl.text = _presentStateCtrl.text;
      _permanentPinCtrl.text = _presentPinCtrl.text;
    }
  }

  Future<void> _handleSubmit() async {
    if (_isUpdatingPending) {
      AppHelpers.showError(
        context,
        'Your previous address change request is still Pending P&A approval.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      AppHelpers.showError(context, 'Please fill in all mandatory address fields marked with *');
      return;
    }

    if (_includePermanent && _sameAsPresent) {
      _syncPermanentFromPresent();
    }

    setState(() => _isSubmitting = true);

    final Map<String, dynamic> payload = {
      'request_type': _requestType,
      'remarks': _remarksCtrl.text.trim(),
    };

    if (_includePresent) {
      payload.addAll({
        'present_address_1': _present1Ctrl.text.trim(),
        'present_address_2': _present2Ctrl.text.trim(),
        'present_address_landmark': _presentLandmarkCtrl.text.trim(),
        'present_ps': _presentPsCtrl.text.trim(),
        'present_po': _presentPoCtrl.text.trim(),
        'present_city': _presentCityCtrl.text.trim(),
        'present_district': _presentDistrictCtrl.text.trim(),
        'present_state': _presentStateCtrl.text.trim(),
        'present_pin': _presentPinCtrl.text.trim(),
      });
    }

    if (_includePermanent) {
      payload['same_as_present'] = _sameAsPresent;
      payload.addAll({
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
      });
    }

    final authProvider = context.read<AuthProvider>();
    String? successMessage;
    try {
      successMessage = await authProvider.submitAddressChangeRequest(payload);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }

    if (!mounted) return;

    if (successMessage != null) {
      AppHelpers.showSuccess(context, successMessage);
      Navigator.pop(context);
    } else {
      AppHelpers.showError(
        context,
        authProvider.errorMessage ?? 'Failed to submit address change request.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AdaptiveAppBar(
        title: Text(
          _isUpdatingPending ? 'Update Pending Request' : 'Request Address Change',
          style: GoogleFonts.poppins(
            fontSize: 17.sp,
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
          top: false,
          child: Row(
            children: [
              Expanded(
                flex: 1,
                child: SizedBox(
                  height: 48.h,
                  child: OutlinedButton(
                    onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.poppins(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 48.h,
                  child: ElevatedButton(
                    onPressed: (_isSubmitting || _isUpdatingPending) ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      elevation: 0,
                    ),
                    child: _isSubmitting
                        ? SizedBox(
                            height: 22.h,
                            width: 22.h,
                            child: !kIsWeb && Platform.isIOS
                                ? const CupertinoActivityIndicator(color: Colors.white)
                                : const CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                          )
                        : Text(
                            _isUpdatingPending ? 'Pending P&A Approval' : 'Submit for P&A Approval',
                            style: GoogleFonts.poppins(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.all(16.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildRequestTypeSelector(),
                SizedBox(height: 16.h),

                if (_includePresent) ...[
                  _buildSectionHeader(
                    title: 'New Present Address',
                    icon: Icons.location_on_rounded,
                    color: AppColors.primary,
                  ),
                  SizedBox(height: 12.h),
                  _buildFormCard(
                    children: [
                      _buildTextField(
                        label: 'Address Line 1',
                        controller: _present1Ctrl,
                        hint: 'House No., Building Name, Street',
                        isRequired: true,
                        maxLength: 200,
                      ),
                      _buildTextField(
                        label: 'Address Line 2',
                        controller: _present2Ctrl,
                        hint: 'Locality, Area, Colony',
                        maxLength: 200,
                      ),
                      _buildTextField(
                        label: 'Landmark',
                        controller: _presentLandmarkCtrl,
                        hint: 'Near famous building / temple / park',
                        maxLength: 50,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              label: 'Police Station',
                              controller: _presentPsCtrl,
                              hint: 'PS Name',
                              maxLength: 50,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: _buildTextField(
                              label: 'Post Office',
                              controller: _presentPoCtrl,
                              hint: 'PO Name',
                              maxLength: 50,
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
                              hint: 'City',
                              maxLength: 50,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: _buildTextField(
                              label: 'District',
                              controller: _presentDistrictCtrl,
                              hint: 'District',
                              maxLength: 50,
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
                              hint: 'State',
                              maxLength: 50,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: _buildTextField(
                              label: 'PIN Code',
                              controller: _presentPinCtrl,
                              hint: '6-digit PIN',
                              keyboardType: TextInputType.number,
                              textInputAction: _includePermanent ? TextInputAction.next : TextInputAction.done,
                              maxLength: 10,
                              validator: (val) {
                                final v = val?.trim() ?? '';
                                if (v.isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(v)) {
                                  return 'Enter 6-digit PIN';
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
                ],

                if (_includePermanent) ...[
                  Container(
                    margin: EdgeInsets.only(bottom: 14.h),
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.copy_all_rounded, color: AppColors.primary, size: 20.sp),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            'Permanent address is same as Present address',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          value: _sameAsPresent,
                          activeTrackColor: AppColors.primary,
                          onChanged: (val) {
                            setState(() {
                              _sameAsPresent = val;
                              if (val) {
                                _syncPermanentFromPresent();
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                  _buildSectionHeader(
                    title: 'New Permanent Address',
                    icon: Icons.home_work_rounded,
                    color: AppColors.secondary,
                  ),
                  SizedBox(height: 12.h),
                  AbsorbPointer(
                    absorbing: _includePermanent && _sameAsPresent,
                    child: Opacity(
                      opacity: (_includePermanent && _sameAsPresent) ? 0.6 : 1.0,
                      child: _buildFormCard(
                        children: [
                          _buildTextField(
                            label: 'Address Line 1',
                            controller: _permanent1Ctrl,
                            hint: 'House No., Village / Town',
                            isRequired: !(_includePermanent && _sameAsPresent),
                            maxLength: 200,
                          ),
                          _buildTextField(
                            label: 'Address Line 2',
                            controller: _permanent2Ctrl,
                            hint: 'Locality, Ward, Block',
                            maxLength: 200,
                          ),
                          _buildTextField(
                            label: 'Address Line 3',
                            controller: _permanent3Ctrl,
                            hint: 'Additional details (if any)',
                            maxLength: 200,
                          ),
                          _buildTextField(
                            label: 'Landmark',
                            controller: _permanentLandmarkCtrl,
                            hint: 'Near famous location',
                            maxLength: 50,
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  label: 'Police Station',
                                  controller: _permanentPsCtrl,
                                  hint: 'PS Name',
                                  maxLength: 50,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: _buildTextField(
                                  label: 'Post Office',
                                  controller: _permanentPoCtrl,
                                  hint: 'PO Name',
                                  maxLength: 50,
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
                                  hint: 'City',
                                  maxLength: 50,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: _buildTextField(
                                  label: 'District',
                                  controller: _permanentDistrictCtrl,
                                  hint: 'District',
                                  maxLength: 50,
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
                                  hint: 'State',
                                  maxLength: 50,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: _buildTextField(
                                  label: 'PIN Code',
                                  controller: _permanentPinCtrl,
                                  hint: '6-digit PIN',
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.next,
                                  maxLength: 10,
                                  validator: (val) {
                                    final v = val?.trim() ?? '';
                                    if (v.isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(v)) {
                                      return 'Enter 6-digit PIN';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                ],

                // Remarks / Reason (Optional)
                _buildFormCard(
                  children: [
                    _buildTextField(
                      label: 'Remarks / Reason (Optional)',
                      controller: _remarksCtrl,
                      hint: 'Optional note for P&A Department...',
                      maxLength: 500,
                      maxLines: 2,
                      textInputAction: TextInputAction.done,
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestTypeSelector() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'SPECIFY WHICH ADDRESS YOU WANT TO CHANGE',
                style: GoogleFonts.poppins(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                ' *',
                style: GoogleFonts.poppins(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          _buildTypeOption('present', 'Present Address'),
          _buildTypeOption('permanent', 'Permanent Address'),
          _buildTypeOption('both', 'Both (Present & Permanent Address)'),
          if (_includePresent) ...[
            SizedBox(height: 8.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 15.sp, color: AppColors.info),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    'Accepting a Present Address change also updates your Correspondence Address automatically.',
                    style: GoogleFonts.poppins(
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypeOption(String value, String label) {
    final selected = _requestType == value;
    return InkWell(
      onTap: () {
        setState(() {
          _requestType = value;
          if (!_includePermanent) {
            _sameAsPresent = false;
          } else if (_sameAsPresent) {
            _syncPermanentFromPresent();
          }
        });
      },
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              size: 19.sp,
              color: selected ? AppColors.primary : AppColors.textTertiary,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13.sp,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.r),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, color: color, size: 18.sp),
        ),
        SizedBox(width: 10.w),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard({required List<Widget> children}) {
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
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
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
    int maxLines = 1,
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
            maxLines: maxLines,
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
