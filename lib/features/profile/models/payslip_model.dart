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
  factory NativePayslipData.fromHtml(String rawHtml, {required int month, required int year}) {
    // Strip HTML comments first so that commented-out template blocks are ignored
    final html = rawHtml.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');

    String clean(String? val) {
      if (val == null) return '';
      return val
          .replaceAll(RegExp(r'&nbsp;|\n|\r|\t'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }

    String extract(dynamic patterns) {
      final List<String> list = patterns is List<String> ? patterns : [patterns.toString()];
      for (final pattern in list) {
        final reg = RegExp(pattern, caseSensitive: false, dotAll: true);
        final match = reg.firstMatch(html);
        if (match != null && match.groupCount >= 1) {
          final res = clean(match.group(1));
          final upper = res.toUpperCase();
          if (res.isNotEmpty &&
              upper != 'NA' &&
              upper != 'N/A' &&
              upper != '-' &&
              upper != 'NULL' &&
              upper != 'NOT FOUND' &&
              upper != 'UNDEFINED') {
            return res;
          }
        }
      }
      return '';
    }

    final empCode = extract([
      r'Emp\s*Code\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'Emp\s*Code\.?:?\s*<[^>]+>\s*([A-Za-z0-9_-]+)',
    ]);
    final empName = extract([
      r'Name\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'Name\.?:?\s*<[^>]+>\s*([^<\n\r]+)',
    ]);
    final designation = extract([
      r'Designation\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'Designation\.?:?\s*<[^>]+>\s*([^<\n\r]+)',
    ]);
    final department = extract([
      r'Department\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'Department\.?:?\s*<[^>]+>\s*([^<\n\r]+)',
    ]);
    final bankAcNo = extract([
      r'Bank\s*A\/?C\s*No\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'Account\s*No\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'Bank\s*A\/?C\s*No\.?:?\s*([0-9A-Za-z]+)',
    ]);
    final ifscCode = extract([
      r'IFSC(?:\s*Code)?\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'IFSC(?:\s*Code)?\.?:?\s*([0-9A-Za-z]+)',
    ]);
    final pan = extract([
      r'PAN(?:\s*No)?\.?:?\s*</span>\s*<span[^>]*class="[^"]*info-value[^"]*"[^>]*>([^<]+)<',
      r'PAN(?:\s*No)?\.?:?\s*([0-9A-Za-z]+)',
    ]);

    String netSalary = extract([
      r'class="[^"]*netpay-value[^"]*">\s*([^<]+)<',
      r'NET\s*PAY[\s\S]*?class="[^"]*netpay-value[^"]*">\s*([^<]+)<',
    ]);
    String grossSalary = extract([
      r'Total\s*Earnings\.?:?\s*</span>\s*<span[^>]*class="[^"]*total-value[^"]*">\s*([^<]+)<',
      r'Total\s*Earnings\.?:?\s*<[^>]+>\s*([^<]+)<',
    ]);
    String totalDeductions = extract([
      r'Total\s*Deductions\.?:?\s*</span>\s*<span[^>]*class="[^"]*total-value[^"]*">\s*([^<]+)<',
      r'Total\s*Deductions\.?:?\s*<[^>]+>\s*([^<]+)<',
    ]);
    String amountInWords = extract([
      r'class="[^"]*words-value[^"]*">\s*([^<]+)<',
      r'Amount\s*in\s*words\.?:?\s*<[^>]+>\s*([^<]+)<',
    ]);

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
      r'<div[^>]*class="[^"]*salary-item[^"]*"[^>]*>\s*<span[^>]*class="[^"]*item-name[^"]*"[^>]*>([^<]+)</span>\s*<span[^>]*class="[^"]*item-amount[^"]*"[^>]*>([^<]+)</span>',
      caseSensitive: false,
    );

    final claimsMatch = RegExp(r'<div[^>]*class="[^"]*claims-column[^"]*"[^>]*>([\s\S]*?)(?:<div[^>]*class="[^"]*deductions-column|$)', caseSensitive: false).firstMatch(html);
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

    final deductionsMatch = RegExp(r'<div[^>]*class="[^"]*deductions-column[^"]*"[^>]*>([\s\S]*?)(?:<div[^>]*class="[^"]*totals-section|$)', caseSensitive: false).firstMatch(html);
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

    int parsedMonth = month;
    int parsedYear = year;
    final titleMatch = RegExp(r'Pay\s*Slip\s*for\s*([A-Za-z]+),?\s*(\d{4})', caseSensitive: false).firstMatch(html);
    if (titleMatch != null) {
      final monthName = titleMatch.group(1)?.toLowerCase();
      final yearStr = titleMatch.group(2);
      const mNames = [
        'january', 'february', 'march', 'april', 'may', 'june',
        'july', 'august', 'september', 'october', 'november', 'december'
      ];
      final idx = mNames.indexOf(monthName ?? '');
      if (idx != -1) parsedMonth = idx + 1;
      if (yearStr != null) parsedYear = int.tryParse(yearStr) ?? year;
    }

    String financialYear = extract([
      r'Financial\s*Year:\s*([^<\n\r]+)',
      r'FY:\s*([^<\n\r]+)',
    ]);
    if (financialYear.isEmpty) {
      financialYear = parsedMonth >= 4 ? '$parsedYear-${parsedYear + 1}' : '${parsedYear - 1}-$parsedYear';
    }

    return NativePayslipData(
      empCode: empCode,
      empName: empName,
      designation: designation,
      department: department,
      bankAcNo: bankAcNo,
      ifscCode: ifscCode,
      pan: pan,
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
      month: parsedMonth,
      year: parsedYear,
      financialYear: financialYear,
    );
  }
}

class PayslipItem {
  final String name;
  final String amount;
  const PayslipItem(this.name, this.amount);
}
