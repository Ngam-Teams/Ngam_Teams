import 'dart:convert';
import 'dart:typed_data';

import '../utils/payslip_saver/payslip_saver.dart';

/// Pure-Dart A4 Official Malaysia Payslip PDF 1.4 generator for Ngam Teams.
/// Zero external packages required; works seamlessly on Web/PWA and Mobile.
class PayslipPdfService {
  static const List<String> _monthNames = [
    '',
    'Januari',
    'Februari',
    'Mac',
    'April',
    'Mei',
    'Jun',
    'Julai',
    'Ogos',
    'September',
    'Oktober',
    'November',
    'Disember',
  ];

  static Future<bool> downloadFromPayslipRow({
    required Map<String, dynamic> row,
    required String businessName,
    String? businessAddress,
    String? businessRegNo,
  }) async {
    final bytes = buildPayslipPdfBytes(
      row: row,
      businessName: businessName,
      businessAddress: businessAddress,
      businessRegNo: businessRegNo,
    );

    final ref = _str(row['payslip_ref']);
    final month = _int(row['month']);
    final year = _int(row['year']);
    final staffName = _str(row['staff_name']).isEmpty
        ? 'staf'
        : _str(row['staff_name'])
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final filename = ref.isNotEmpty
        ? 'slip_gaji_$ref.pdf'
        : 'slip_gaji_${staffName}_${year}_${month.toString().padLeft(2, '0')}.pdf';

    return savePayslipPdfBytes(bytes: bytes, filename: filename);
  }

  static Uint8List buildPayslipPdfBytes({
    required Map<String, dynamic> row,
    required String businessName,
    String? businessAddress,
    String? businessRegNo,
  }) {
    const double w = 595.28;
    const double h = 841.89;
    const double m = 42.0;

    final month = _int(row['month']);
    final year = _int(row['year']);
    final monthLabel = (month >= 1 && month <= 12)
        ? '${_monthNames[month]} $year'
        : '$month/$year';

    final staffName = _str(row['staff_name']).isNotEmpty
        ? _str(row['staff_name'])
        : 'Pekerja';
    final staffRole = _str(row['designation']).isNotEmpty
        ? _str(row['designation'])
        : 'Staf';
    final staffCode = _str(row['staff_code']);
    final payslipRef = _str(row['payslip_ref']).isNotEmpty
        ? _str(row['payslip_ref'])
        : 'PS$year${month.toString().padLeft(2, '0')}';
    final epfNumber = _str(row['epf_number']);
    final socsoNumber = _str(row['socso_number']);
    final taxNumber = _str(row['tax_number']);
    final bankName = _str(row['bank_name']);
    final bankAccountMasked = _str(row['bank_account_masked']);
    final status = _str(row['status']).toUpperCase();
    final paymentRef = _str(row['payment_reference']);
    final paidAt = _str(row['paid_at']);
    final ackAt = _str(row['acknowledged_at']);

    final baseSalary = _num(row['base_salary']);
    final allowance = _num(row['fixed_allowance']);
    final overtimeHours = _num(row['overtime_hours']);
    final overtimePay = _num(row['overtime_pay']);
    final serviceComm = _num(row['service_commission']);
    final productComm = _num(row['product_commission']);
    final bonus = _num(row['bonus_or_allowance']) +
        _num(row['claims_reimbursement']) +
        _num(row['tips_share']);
    final grossPay = _num(row['gross_pay']);

    final epfEmp = _num(row['epf_employee']);
    final socsoEmp = _num(row['socso_employee']);
    final eisEmp = _num(row['eis_employee']);
    final pcbTax = _num(row['pcb_tax']);
    final unpaidLeaveDays = _num(row['unpaid_leave_days']);
    final unpaidLeaveDed = _num(row['unpaid_leave_deduction']);
    final otherDed = _num(row['penalty_or_deduction']);
    final totalDed = _num(row['total_deductions']);
    final netPay = _num(row['net_pay']);

    final epfEr = _num(row['epf_employer']);
    final socsoEr = _num(row['socso_employer']);
    final eisEr = _num(row['eis_employer']);
    final hrdfEr = _num(row['hrdf_employer']);
    final daysPresent = _int(row['working_days_present']);

    final buf = StringBuffer();

    // Header banner (teal-slate Ngam Business / Teams branding)
    buf.writeln('0.059 0.463 0.431 rg');
    buf.writeln('0 ${(h - 108).toStringAsFixed(2)} $w 108 re f');

    // Vector Ngam emblem badge
    buf.writeln('1 1 1 rg');
    buf.writeln('$m ${(h - 82).toStringAsFixed(2)} 46 46 re f');
    buf.writeln('0.059 0.463 0.431 rg');
    _text(buf, 'N', m + 14, h - 68, 28, bold: true);

    // Company info on header
    buf.writeln('1 1 1 rg');
    _text(buf, businessName.isEmpty ? 'Ngam Business' : businessName,
        m + 58, h - 46, 15, bold: true);
    if (businessRegNo != null && businessRegNo.trim().isNotEmpty) {
      _text(buf, 'SSM: $businessRegNo', m + 58, h - 62, 8.5);
    }
    if (businessAddress != null && businessAddress.trim().isNotEmpty) {
      final shortAddr = businessAddress.length > 54
          ? '${businessAddress.substring(0, 54)}...'
          : businessAddress;
      _text(buf, shortAddr, m + 58, h - 75, 8.5);
    }

    // Right side title
    _textRight(buf, 'SLIP GAJI RASMI / PAYSLIP', w - m, h - 46, 13, bold: true);
    _textRight(buf, 'Tempoh: $monthLabel', w - m, h - 63, 9.5);
    _textRight(buf, 'Rujukan: $payslipRef', w - m, h - 77, 9);

    double y = h - 134;

    // Employee & Statutory Details box
    buf.writeln('0.965 0.973 0.980 rg');
    buf.writeln('$m ${(y - 84).toStringAsFixed(2)} ${(w - 2 * m).toStringAsFixed(2)} 84 re f');
    buf.writeln('0.86 0.89 0.92 RG 0.7 w');
    buf.writeln('$m ${(y - 84).toStringAsFixed(2)} ${(w - 2 * m).toStringAsFixed(2)} 84 re S');

    buf.writeln('0.12 0.16 0.23 rg');
    final col2 = w / 2 + 8;
    _kv(buf, 'Nama Pekerja', staffName, m + 12, y - 18, 92);
    _kv(buf, 'Jawatan', staffRole, m + 12, y - 34, 92);
    _kv(buf, 'Kod Staf', staffCode.isEmpty ? '-' : staffCode, m + 12, y - 50, 92);
    _kv(buf, 'Kehadiran', '$daysPresent hari hadir', m + 12, y - 66, 92);

    _kv(buf, 'No. KWSP (EPF)', epfNumber.isEmpty ? '-' : epfNumber, col2, y - 18, 88);
    _kv(buf, 'No. PERKESO', socsoNumber.isEmpty ? '-' : socsoNumber, col2, y - 34, 88);
    _kv(buf, 'No. Cukai (LHDN)', taxNumber.isEmpty ? '-' : taxNumber, col2, y - 50, 88);
    _kv(buf, 'Bank / Akaun',
        bankName.isEmpty && bankAccountMasked.isEmpty
            ? '-'
            : '$bankName $bankAccountMasked'.trim(),
        col2, y - 66, 88);

    y -= 104;

    // Two-column table: Earnings (left) & Deductions (right)
    final double tableW = (w - 2 * m - 14) / 2;
    final double leftX = m;
    final double rightX = m + tableW + 14;

    // Section headers
    buf.writeln('0.059 0.463 0.431 rg');
    buf.writeln('$leftX ${(y - 22).toStringAsFixed(2)} ${tableW.toStringAsFixed(2)} 22 re f');
    buf.writeln('0.72 0.16 0.20 rg');
    buf.writeln('$rightX ${(y - 22).toStringAsFixed(2)} ${tableW.toStringAsFixed(2)} 22 re f');

    buf.writeln('1 1 1 rg');
    _text(buf, 'PENDAPATAN / EARNINGS', leftX + 10, y - 15, 9, bold: true);
    _textRight(buf, 'RM', leftX + tableW - 10, y - 15, 9, bold: true);
    _text(buf, 'POTONGAN / DEDUCTIONS', rightX + 10, y - 15, 9, bold: true);
    _textRight(buf, 'RM', rightX + tableW - 10, y - 15, 9, bold: true);

    final earningsRows = <List<String>>[
      ['Gaji Pokok / Basic Salary', _rm(baseSalary)],
      ['Elaun Tetap / Fixed Allowance', _rm(allowance)],
      [
        'Kerja Lebih Masa (${overtimeHours.toStringAsFixed(1)} jam)',
        _rm(overtimePay)
      ],
      ['Komisen Servis', _rm(serviceComm)],
      ['Komisen Produk', _rm(productComm)],
      ['Bonus / Tuntutan / Tip', _rm(bonus)],
    ];

    final deductionRows = <List<String>>[
      ['KWSP (EPF) Pekerja', _rm(epfEmp)],
      ['PERKESO (SOCSO) Pekerja', _rm(socsoEmp)],
      ['SIP (EIS) Pekerja', _rm(eisEmp)],
      ['PCB / MTD (LHDN)', _rm(pcbTax)],
      [
        'Cuti Tanpa Gaji (${unpaidLeaveDays.toStringAsFixed(1)} hari)',
        _rm(unpaidLeaveDed)
      ],
      ['Potongan Lain', _rm(otherDed)],
    ];

    double rowY = y - 38;
    for (int i = 0; i < 6; i++) {
      if (i.isOdd) {
        buf.writeln('0.975 0.980 0.985 rg');
        buf.writeln('$leftX ${(rowY - 5).toStringAsFixed(2)} ${tableW.toStringAsFixed(2)} 19 re f');
        buf.writeln('$rightX ${(rowY - 5).toStringAsFixed(2)} ${tableW.toStringAsFixed(2)} 19 re f');
      }
      buf.writeln('0.15 0.19 0.25 rg');
      _text(buf, earningsRows[i][0], leftX + 10, rowY, 8.8);
      _textRight(buf, earningsRows[i][1], leftX + tableW - 10, rowY, 8.8, bold: true);

      _text(buf, deductionRows[i][0], rightX + 10, rowY, 8.8);
      _textRight(buf, deductionRows[i][1], rightX + tableW - 10, rowY, 8.8, bold: true);
      rowY -= 20;
    }

    // Subtotals
    buf.writeln('0.92 0.96 0.95 rg');
    buf.writeln('$leftX ${(rowY - 7).toStringAsFixed(2)} ${tableW.toStringAsFixed(2)} 22 re f');
    buf.writeln('0.99 0.93 0.94 rg');
    buf.writeln('$rightX ${(rowY - 7).toStringAsFixed(2)} ${tableW.toStringAsFixed(2)} 22 re f');

    buf.writeln('0.05 0.35 0.32 rg');
    _text(buf, 'GAJI KASAR / GROSS PAY', leftX + 10, rowY, 9, bold: true);
    _textRight(buf, 'RM ${_rm(grossPay)}', leftX + tableW - 10, rowY, 9.5, bold: true);

    buf.writeln('0.65 0.12 0.16 rg');
    _text(buf, 'JUMLAH POTONGAN', rightX + 10, rowY, 9, bold: true);
    _textRight(buf, 'RM ${_rm(totalDed)}', rightX + tableW - 10, rowY, 9.5, bold: true);

    y = rowY - 34;

    // Net Pay Highlight Banner
    buf.writeln('0.059 0.463 0.431 rg');
    buf.writeln('$m ${(y - 46).toStringAsFixed(2)} ${(w - 2 * m).toStringAsFixed(2)} 46 re f');
    buf.writeln('1 1 1 rg');
    _text(buf, 'GAJI BERSIH DITERIMA / NET PAY', m + 16, y - 19, 10, bold: true);
    final statusNote = status == 'PAID'
        ? 'Status: DIBAYAR${paidAt.isNotEmpty ? ' (${paidAt.substring(0, paidAt.length >= 10 ? 10 : paidAt.length)})' : ''}${paymentRef.isNotEmpty ? ' • Ruj: $paymentRef' : ''}'
        : 'Status: DILULUSKAN (MENUNGGU PEMBAYARAN)';
    _text(buf, statusNote, m + 16, y - 35, 8.2);
    _textRight(buf, 'RM ${_rm(netPay)}', w - m - 16, y - 28, 18, bold: true);

    y -= 68;

    // Employer Statutory Contributions Box
    buf.writeln('0.965 0.973 0.980 rg');
    buf.writeln('$m ${(y - 68).toStringAsFixed(2)} ${(w - 2 * m).toStringAsFixed(2)} 68 re f');
    buf.writeln('0.86 0.89 0.92 RG 0.7 w');
    buf.writeln('$m ${(y - 68).toStringAsFixed(2)} ${(w - 2 * m).toStringAsFixed(2)} 68 re S');

    buf.writeln('0.12 0.16 0.23 rg');
    _text(buf, 'CARUMAN STATUTORI MAJIKAN / EMPLOYER CONTRIBUTIONS (UNTUK MAKLUMAN)',
        m + 12, y - 18, 8.5, bold: true);
    final erColW = (w - 2 * m - 24) / 4;
    _statCell(buf, 'KWSP Majikan', 'RM ${_rm(epfEr)}', m + 12, y - 40);
    _statCell(buf, 'PERKESO Majikan', 'RM ${_rm(socsoEr)}', m + 12 + erColW, y - 40);
    _statCell(buf, 'SIP (EIS) Majikan', 'RM ${_rm(eisEr)}', m + 12 + erColW * 2, y - 40);
    _statCell(buf, 'HRD Corp', 'RM ${_rm(hrdfEr)}', m + 12 + erColW * 3, y - 40);

    y -= 92;

    // Staff acknowledgement line if signed
    if (ackAt.isNotEmpty) {
      buf.writeln('0.05 0.45 0.30 rg');
      final shortAck = ackAt.length >= 16 ? ackAt.substring(0, 16).replaceFirst('T', ' ') : ackAt;
      _text(buf, 'Disahkan diterima secara digital oleh pekerja pada $shortAck', m, y, 8.5, bold: true);
      y -= 18;
    }

    // Footer disclaimer
    buf.writeln('0.45 0.50 0.56 rg');
    _text(
      buf,
      'Dokumen ini dijana secara automatik oleh sistem Ngam Business & Ngam Teams (Akta Kerja 1955 Malaysia).',
      m,
      54,
      8,
    );
    _text(
      buf,
      'Tiada tandatangan fizikal diperlukan. Simpan slip gaji ini sebagai rekod rasmi cukai & kewangan anda.',
      m,
      42,
      8,
    );

    return _wrapSinglePagePdf(buf.toString(), w, h);
  }

  static void _kv(StringBuffer buf, String label, String val, double x, double y, double labelW) {
    buf.writeln('0.40 0.45 0.52 rg');
    _text(buf, '$label:', x, y, 8.2);
    buf.writeln('0.10 0.14 0.20 rg');
    final safeVal = val.length > 26 ? '${val.substring(0, 26)}...' : val;
    _text(buf, safeVal, x + labelW, y, 8.5, bold: true);
  }

  static void _statCell(StringBuffer buf, String label, String val, double x, double y) {
    buf.writeln('0.40 0.45 0.52 rg');
    _text(buf, label, x, y, 8);
    buf.writeln('0.10 0.14 0.20 rg');
    _text(buf, val, x, y - 14, 9.5, bold: true);
  }

  static void _text(StringBuffer buf, String text, double x, double y, double size,
      {bool bold = false}) {
    final font = bold ? '/F2' : '/F1';
    buf.writeln('BT $font ${size.toStringAsFixed(1)} Tf ${x.toStringAsFixed(2)} ${y.toStringAsFixed(2)} Td (${_escape(text)}) Tj ET');
  }

  static void _textRight(StringBuffer buf, String text, double rightX, double y, double size,
      {bool bold = false}) {
    final approxW = text.length * size * (bold ? 0.54 : 0.50);
    _text(buf, text, rightX - approxW, y, size, bold: bold);
  }

  static String _escape(String s) {
    final ascii = s.replaceAll(RegExp(r'[^\x20-\x7E]'), ' ');
    return ascii
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
  }

  static Uint8List _wrapSinglePagePdf(String contentStream, double w, double h) {
    final streamBytes = utf8.encode(contentStream);
    final objects = <String>[
      '1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n',
      '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n',
      '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 ${w.toStringAsFixed(2)} ${h.toStringAsFixed(2)}] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >> endobj\n',
      '4 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj\n',
      '5 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >> endobj\n',
      '6 0 obj << /Length ${streamBytes.length} >>\nstream\n$contentStream\nendstream\nendobj\n',
    ];

    final out = BytesBuilder();
    out.add(utf8.encode('%PDF-1.4\n'));
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(out.length);
      out.add(utf8.encode(obj));
    }
    final xrefPos = out.length;
    out.add(utf8.encode('xref\n0 ${objects.length + 1}\n'));
    out.add(utf8.encode('0000000000 65535 f \n'));
    for (int i = 1; i < offsets.length; i++) {
      out.add(utf8.encode('${offsets[i].toString().padLeft(10, '0')} 00000 n \n'));
    }
    out.add(utf8.encode(
      'trailer << /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefPos\n%%EOF\n',
    ));
    return out.toBytes();
  }

  static String _rm(double v) => v.toStringAsFixed(2);
  static double _num(dynamic v) => (v as num?)?.toDouble() ?? 0.0;
  static int _int(dynamic v) => (v as num?)?.toInt() ?? 0;
  static String _str(dynamic v) => (v ?? '').toString().trim();
}
