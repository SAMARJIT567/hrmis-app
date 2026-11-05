// ============================================================
// 📁 lib/features/profile/models/payslip_model.dart
// ============================================================
// Model for Native In-App Payslip Display
// ============================================================

class NativePayslipData {
  final String empCode;
  final String empName;
  final String designation;
  final String department;
  final String bankAcNo;
  final String ifscCode;
  final String pan;
  final String grossSalary;
  final String totalDeductions;
  final String netSalary;
  final String amountInWords;
  final List<PayslipItem> earnings;
  final List<PayslipItem> deductions;
  final int month;
  final int year;
  final String financialYear;

  const NativePayslipData({
    required this.empCode,
    required this.empName,
    required this.designation,
    required this.department,
    required this.bankAcNo,
    required this.ifscCode,
    required this.pan,
    required this.grossSalary,
    required this.totalDeductions,
    required this.netSalary,
    required this.amountInWords,
    this.earnings = const [],
    this.deductions = const [],
    required this.month,
    required this.year,
    required this.financialYear,
  });

  NativePayslipData copyWith({
    String? empCode,
    String? empName,
    String? designation,
    String? department,
    String? bankAcNo,
    String? ifscCode,
    String? pan,
    String? grossSalary,
    String? totalDeductions,
    String? netSalary,
    String? amountInWords,
    List<PayslipItem>? earnings,
    List<PayslipItem>? deductions,
    int? month,
    int? year,
    String? financialYear,
  }) {
    return NativePayslipData(
      empCode: empCode ?? this.empCode,
      empName: empName ?? this.empName,
      designation: designation ?? this.designation,
      department: department ?? this.department,
      bankAcNo: bankAcNo ?? this.bankAcNo,
      ifscCode: ifscCode ?? this.ifscCode,
      pan: pan ?? this.pan,
      grossSalary: grossSalary ?? this.grossSalary,
      totalDeductions: totalDeductions ?? this.totalDeductions,
      netSalary: netSalary ?? this.netSalary,
      amountInWords: amountInWords ?? this.amountInWords,
      earnings: earnings ?? this.earnings,
      deductions: deductions ?? this.deductions,
      month: month ?? this.month,
      year: year ?? this.year,
      financialYear: financialYear ?? this.financialYear,
    );
  }

  /// Factory to parse from GMDA Finance HTML response
  factory NativePayslipData.fromHtml(String html, {required int month, required int year}) {
    String clean(String? val) {
      if (val == null) return '';
      return val
          .replaceAll(RegExp(r'&nbsp;|\n|\r|\t'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }

    String extract(String pattern) {
      final reg = RegExp(pattern, caseSensitive: false);
      final match = reg.firstMatch(html);
      return clean(match?.group(1));
    }

    final empCode = extract(r'Emp Code:</span>\s*<span class="info-value">([^<]+)<');
    final empName = extract(r'Name:</span>\s*<span class="info-value">([^<]+)<');
    final designation = extract(r'Designation:</span>\s*<span class="info-value">([^<]+)<');
    final department = extract(r'Department:</span>\s*<span class="info-value">([^<]+)<');
    final bankAcNo = extract(r'Bank A/C No\.:</span>\s*<span class="info-value">([^<]+)<');
    final ifscCode = extract(r'IFSC Code:</span>\s*<span class="info-value">([^<]+)<');
    final pan = extract(r'PAN:</span>\s*<span class="info-value">([^<]+)<');

    String netSalary = extract(r'class="netpay-value">\s*([^<]+)<');
    String grossSalary = extract(r'Total Earnings:</span>\s*<span class="total-value">\s*([^<]+)<');
    String totalDeductions = extract(r'Total Deductions:</span>\s*<span class="total-value">\s*([^<]+)<');
    String amountInWords = extract(r'class="words-value">\s*([^<]+)<');

    // Clean up currency signs (ensure clean ₹ symbol)
    String formatCurrency(String val) {
      if (val.isEmpty) return '₹0.00';
      val = val.replaceAll('â‚¹', '₹').replaceAll('?', '₹').trim();
      if (!val.startsWith('₹') && !val.startsWith('Rs')) {
        val = '₹$val';
      }
      return val;
    }

    netSalary = formatCurrency(netSalary);
    grossSalary = formatCurrency(grossSalary);
    totalDeductions = formatCurrency(totalDeductions);

    // Extract individual line items if present in HTML
    final List<PayslipItem> earnings = [];
    final List<PayslipItem> deductions = [];

    final itemRegex = RegExp(
      r'<div class="salary-item">\s*<span class="item-name">([^<]+)</span>\s*<span class="item-amount">([^<]+)</span>',
      caseSensitive: false,
    );

    final claimsMatch = RegExp(r'<div class="claims-column">(.*?)(?:<div class="deductions-column">|$)', dotAll: true).firstMatch(html);
    if (claimsMatch != null) {
      final claimsHtml = claimsMatch.group(1) ?? '';
      for (final m in itemRegex.allMatches(claimsHtml)) {
        final name = clean(m.group(1));
        final amt = formatCurrency(clean(m.group(2)));
        if (name.isNotEmpty) {
          earnings.add(PayslipItem(name, amt));
        }
      }
    }

    final deductionsMatch = RegExp(r'<div class="deductions-column">(.*?)(?:<!-- Totals Section -->|<div class="totals-section">|$)', dotAll: true).firstMatch(html);
    if (deductionsMatch != null) {
      final deductionsHtml = deductionsMatch.group(1) ?? '';
      for (final m in itemRegex.allMatches(deductionsHtml)) {
        final name = clean(m.group(1));
        final amt = formatCurrency(clean(m.group(2)));
        if (name.isNotEmpty) {
          deductions.add(PayslipItem(name, amt));
        }
      }
    }

    // Fallback if column classes weren't found
    if (earnings.isEmpty && deductions.isEmpty) {
      for (final m in itemRegex.allMatches(html)) {
        final name = clean(m.group(1));
        final amt = formatCurrency(clean(m.group(2)));
        if (name.isNotEmpty) {
          earnings.add(PayslipItem(name, amt));
        }
      }
    }

    String financialYear = extract(r'Financial Year:\s*([^<\n\r]+)');
    if (financialYear.isEmpty) {
      financialYear = month >= 4 ? '$year-${year + 1}' : '${year - 1}-$year';
    }

    return NativePayslipData(
      empCode: empCode.isNotEmpty ? empCode : 'N/A',
      empName: empName.isNotEmpty ? empName : 'N/A',
      designation: designation.isNotEmpty ? designation : 'N/A',
      department: department.isNotEmpty ? department : 'N/A',
      bankAcNo: bankAcNo.isNotEmpty ? bankAcNo : 'N/A',
      ifscCode: ifscCode.isNotEmpty ? ifscCode : 'N/A',
      pan: pan.isNotEmpty ? pan : 'N/A',
      grossSalary: grossSalary,
      totalDeductions: totalDeductions,
      netSalary: netSalary,
      amountInWords: amountInWords.isNotEmpty
          ? amountInWords.toLowerCase().replaceAllMapped(
              RegExp(r'\b[a-z]'),
              (match) => match.group(0)!.toUpperCase(),
            )
          : '',
      earnings: earnings,
      deductions: deductions,
      month: month,
      year: year,
      financialYear: financialYear,
    );
  }
}

class PayslipItem {
  final String name;
  final String amount;
  const PayslipItem(this.name, this.amount);
}
