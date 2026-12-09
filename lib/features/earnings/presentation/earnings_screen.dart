import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/services/payslip_pdf_service.dart';
import '../../../core/services/teams_supabase_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/malaysia_payroll_calculator.dart';
import '../../../widgets/glass_toast.dart';

// ============================================================
// EarningsScreen — Live Malaysia Payroll Estimate & Official Payslips
// Synced securely with Ngam Business (staff_payslips + RLS)
// ============================================================

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isLoading = true;
  final Set<String> _acknowledgingIds = {};
  final Set<String> _downloadingIds = {};
  final Set<String> _expandedPayslipIds = {};

  // Live current month calculation
  MalaysiaPayrollBreakdown? _liveEstimate;
  int _daysPresent = 0;
  double _overtimeHours = 0.0;
  double _overtimePay = 0.0;
  double _unpaidLeaveDays = 0.0;
  double _fixedAllowance = 0.0;
  double _basicSalary = 0.0;
  double _commissionMonth = 0.0;
  String _statutoryCategoryLabel = 'Warganegara (< 60 tahun)';
  bool _hasPayrollSettings = false;

  // Business info for PDF header
  String _businessName = 'Ngam Business';
  String? _businessAddress;
  String? _businessRegNo;

  List<Map<String, dynamic>> _publishedPayslips = [];
  List<Map<String, dynamic>> _commissionsToday = [];

  static const List<String> _malayMonths = [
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

  static const List<String> _shortMonths = [
    '',
    'Jan',
    'Feb',
    'Mac',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Ogo',
    'Sep',
    'Okt',
    'Nov',
    'Dis',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadPayrollData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String get _currentMonthShort {
    final now = DateTime.now();
    return '${_shortMonths[now.month]} ${now.year}';
  }

  String get _currentMonthFull {
    final now = DateTime.now();
    return '${_malayMonths[now.month]} ${now.year}';
  }

  Future<void> _loadPayrollData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final now = DateTime.now();
      final results = await Future.wait([
        TeamsSupabaseService.instance.fetchMyPayrollSettings(),
        TeamsSupabaseService.instance.fetchMyPayroll(),
        TeamsSupabaseService.instance.fetchMyTempahan(),
        TeamsSupabaseService.instance.fetchMyMonthlyAttendanceSummary(
          year: now.year,
          month: now.month,
        ),
        TeamsSupabaseService.instance.fetchMyApprovedUnpaidLeaveDays(
          year: now.year,
          month: now.month,
        ),
        TeamsSupabaseService.instance.fetchBusinessBasicInfo(),
      ]);

      final settings = results[0] as Map<String, dynamic>?;
      final payslips = results[1] as List<Map<String, dynamic>>;
      final tempahan = results[2] as List<Map<String, dynamic>>;
      final attSummary = results[3] as Map<String, dynamic>;
      final unpaidDays = results[4] as double;
      final bizInfo = results[5] as Map<String, dynamic>?;

      if (!mounted) return;

      // Business details
      String bizName = 'Ngam Business';
      String? bizAddr;
      String? bizReg;
      if (bizInfo != null) {
        bizName = (bizInfo['business_name'] as String?)?.trim().isNotEmpty == true
            ? bizInfo['business_name'].toString().trim()
            : 'Ngam Business';
        final parts = [
          bizInfo['address_line'],
          bizInfo['business_city'],
          bizInfo['state'],
        ]
            .where((e) => e != null && e.toString().trim().isNotEmpty)
            .map((e) => e.toString().trim())
            .toList();
        if (parts.isNotEmpty) bizAddr = parts.join(', ');
        bizReg = bizInfo['ssm_number']?.toString().trim();
      }

      // Payroll settings
      double basic = 0.0;
      double allowance = 0.0;
      double serviceCommRate = 0.0;
      String? myStaffId;
      String citizenship = 'malaysian';
      String ageGroup = 'under_60';
      String maritalStatus = 'single';
      int childrenCount = 0;
      bool epfEnabled = true;
      bool socsoEnabled = true;
      bool eisEnabled = true;
      bool pcbEnabled = false;
      bool hrdfEnabled = false;
      double epfEmpRate = 11.0;
      double pcbMonthlyOverride = 0.0;
      double hourlyOtRate = 0.0;

      if (settings != null) {
        basic = (settings['base_salary'] as num?)?.toDouble() ?? 0.0;
        allowance = (settings['fixed_allowance'] as num?)?.toDouble() ?? 0.0;
        serviceCommRate =
            (settings['service_commission_rate'] as num?)?.toDouble() ?? 0.0;
        myStaffId = settings['staff_id']?.toString();
        citizenship = (settings['citizenship'] as String?) ?? 'malaysian';
        ageGroup = (settings['age_group'] as String?) ?? 'under_60';
        maritalStatus = (settings['marital_status'] as String?) ?? 'single';
        childrenCount = (settings['children_count'] as num?)?.toInt() ?? 0;
        epfEnabled = (settings['epf_enabled'] as bool?) ?? true;
        socsoEnabled = (settings['socso_enabled'] as bool?) ?? true;
        eisEnabled = (settings['eis_enabled'] as bool?) ?? true;
        pcbEnabled = (settings['pcb_enabled'] as bool?) ?? false;
        hrdfEnabled = (settings['hrdf_enabled'] as bool?) ?? false;
        epfEmpRate =
            (settings['epf_employee_rate'] as num?)?.toDouble() ?? 11.0;
        pcbMonthlyOverride =
            (settings['pcb_monthly_override'] as num?)?.toDouble() ?? 0.0;
        hourlyOtRate =
            (settings['hourly_ot_rate'] as num?)?.toDouble() ?? 0.0;
      }

      // Filter current month completed bookings for commission
      final monthPrefix =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final todayStr = now.toIso8601String().substring(0, 10);
      double commMonth = 0.0;
      final List<Map<String, dynamic>> commTodayList = [];

      for (final b in tempahan) {
        final bStatus = (b['status'] as String? ?? '').toLowerCase();
        if (bStatus != 'completed') continue;
        if (myStaffId != null &&
            b['staff_id'] != null &&
            b['staff_id'].toString() != myStaffId) {
          continue;
        }
        final bDate = (b['booking_date'] as String? ?? '');
        if (!bDate.startsWith(monthPrefix)) continue;

        final price = (b['total_price'] as num?)?.toDouble() ??
            (b['total_amount'] as num?)?.toDouble() ??
            0.0;
        final comm = (b['commission_amount'] as num?)?.toDouble() ??
            (price * (serviceCommRate / 100.0));
        if (comm > 0) {
          commMonth += comm;
          if (bDate == todayStr) {
            commTodayList.add({
              'service': b['service_name'] ?? b['title'] ?? 'Perkhidmatan',
              'time': b['booking_time'] ?? '',
              'price': price,
              'comm': comm,
            });
          }
        }
      }

      final daysPresent = (attSummary['days_present'] as num?)?.toInt() ?? 0;
      final otHours = (attSummary['overtime_hours'] as num?)?.toDouble() ?? 0.0;

      // Overtime pay (Employment Act 1955: base/26/8*1.5 unless custom hourly rate set)
      final effectiveOtRate = hourlyOtRate > 0
          ? hourlyOtRate
          : MalaysiaPayrollCalculator.defaultHourlyOtRate(basic);
      final overtimePay =
          double.parse((otHours * effectiveOtRate).toStringAsFixed(2));
      final unpaidLeaveDed =
          MalaysiaPayrollCalculator.unpaidLeaveDeduction(basic, unpaidDays);

      final estimate = MalaysiaPayrollCalculator.calculate(
        baseSalary: basic,
        fixedAllowance: allowance,
        overtimePay: overtimePay,
        serviceCommission: commMonth,
        unpaidLeaveDeduction: unpaidLeaveDed,
        epfEnabled: epfEnabled,
        epfEmployeeRate: epfEmpRate,
        socsoEnabled: socsoEnabled,
        eisEnabled: eisEnabled,
        pcbEnabled: pcbEnabled,
        pcbMonthlyOverride: pcbMonthlyOverride,
        hrdfEnabled: hrdfEnabled,
        citizenship: citizenship,
        ageGroup: ageGroup,
        maritalStatus: maritalStatus,
        childrenCount: childrenCount,
      );

      setState(() {
        _businessName = bizName;
        _businessAddress = bizAddr;
        _businessRegNo = bizReg;
        _hasPayrollSettings = settings != null;
        _basicSalary = basic;
        _fixedAllowance = allowance;
        _commissionMonth = commMonth;
        _daysPresent = daysPresent;
        _overtimeHours = otHours;
        _overtimePay = overtimePay;
        _unpaidLeaveDays = unpaidDays;
        _statutoryCategoryLabel = _categoryLabel(citizenship, ageGroup);
        _liveEstimate = estimate;
        _commissionsToday = commTodayList;
        _publishedPayslips = payslips;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _categoryLabel(String citizenship, String ageGroup) {
    if (citizenship == 'foreign') return 'Pekerja Asing';
    if (ageGroup == '60_and_above') return 'Warganegara (60+ tahun)';
    return 'Warganegara (< 60 tahun)';
  }

  Future<void> _acknowledgePayslip(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;

    setState(() => _acknowledgingIds.add(id));
    final res = await TeamsSupabaseService.instance.acknowledgeMyPayslip(id);
    if (!mounted) return;
    setState(() => _acknowledgingIds.remove(id));

    if (res['success'] == true) {
      showGlassToast(context, 'Slip gaji berjaya disahkan terima.');
      await _loadPayrollData();
    } else {
      showGlassToast(
        context,
        res['message']?.toString() ?? 'Gagal mengesahkan slip gaji.',
      );
    }
  }

  Future<void> _downloadPayslipPdf(Map<String, dynamic> row) async {
    final id = row['id']?.toString() ?? 'pdf';
    setState(() => _downloadingIds.add(id));
    try {
      final ok = await PayslipPdfService.downloadFromPayslipRow(
        row: row,
        businessName: _businessName,
        businessAddress: _businessAddress,
        businessRegNo: _businessRegNo,
      );
      if (!mounted) return;
      showGlassToast(
        context,
        ok
            ? 'Slip gaji rasmi PDF berjaya dimuat turun.'
            : 'Gagal menjana fail PDF slip gaji.',
      );
    } finally {
      if (mounted) setState(() => _downloadingIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedArrowLeft01,
            color: isDark ? Colors.white : Colors.black87,
            size: 22,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gaji & Slip Gaji Saya',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF1E293B),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Anggaran langsung, potongan statutori & arkib PDF rasmi',
              style: TextStyle(
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat semula',
            onPressed: _isLoading ? null : _loadPayrollData,
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedRefresh,
              color: isDark ? Colors.white70 : Colors.black87,
              size: 20,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelColor: isDark ? Colors.white : AppColors.primary,
          unselectedLabelColor: isDark ? Colors.white54 : Colors.black54,
          tabs: [
            Tab(text: 'Bulan Semasa ($_currentMonthShort)'),
            Tab(
              text: _publishedPayslips.isEmpty
                  ? 'Arkib Slip Gaji'
                  : 'Arkib Slip (${_publishedPayslips.length})',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCurrentMonthTab(isDark),
                _buildHistoryTab(isDark),
              ],
            ),
    );
  }

  Widget _buildCurrentMonthTab(bool isDark) {
    final est = _liveEstimate;
    final netPay = est?.netPay ?? 0.0;
    final grossPay = est?.grossPay ?? 0.0;
    final overtimePay = _overtimePay;
    final unpaidDed = est?.unpaidLeaveDeduction ?? 0.0;

    return RefreshIndicator(
      onRefresh: _loadPayrollData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Net Pay Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F766E).withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Anggaran Gaji Bersih ($_currentMonthFull)',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'ANGGARAN LANGSUNG',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'RM ${netPay.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gaji Kasar: RM ${grossPay.toStringAsFixed(2)}  •  Kehadiran: $_daysPresent hari',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _heroMetric(
                          'Gaji Pokok',
                          'RM ${_basicSalary.toStringAsFixed(2)}',
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'OT (${_overtimeHours.toStringAsFixed(1)} jam)',
                          'RM ${overtimePay.toStringAsFixed(2)}',
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'Komisen Bulan Ini',
                          'RM ${_commissionMonth.toStringAsFixed(2)}',
                          valueColor: const Color(0xFFFDE047),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (!_hasPayrollSettings) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedInformationCircle,
                      color: Color(0xFFD97706),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tetapan gaji pokok anda belum dikonfigurasi oleh majikan dalam Ngam Business.',
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black87,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 22),

            // Itemized Earnings Card
            _sectionHeader('Pecahan Pendapatan', isDark),
            const SizedBox(height: 10),
            _surfaceCard(
              isDark: isDark,
              child: Column(
                children: [
                  _amountRow('Gaji Pokok', _basicSalary, isDark),
                  _thinDivider(isDark),
                  _amountRow('Elaun Tetap', _fixedAllowance, isDark),
                  _thinDivider(isDark),
                  _amountRow(
                    'Kerja Lebih Masa (${_overtimeHours.toStringAsFixed(1)} jam)',
                    overtimePay,
                    isDark,
                  ),
                  _thinDivider(isDark),
                  _amountRow('Komisen Servis Bulan Ini', _commissionMonth, isDark),
                  _thinDivider(isDark),
                  _amountRow(
                    'Jumlah Gaji Kasar',
                    grossPay,
                    isDark,
                    bold: true,
                    valueColor: const Color(0xFF0F766E),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Statutory Deductions Card
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionHeader('Potongan Statutori Malaysia', isDark),
                Text(
                  _statutoryCategoryLabel,
                  style: TextStyle(
                    color: isDark ? Colors.white54 : Colors.black54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _surfaceCard(
              isDark: isDark,
              child: Column(
                children: [
                  _amountRow(
                    'KWSP (EPF) Pekerja',
                    est?.epfEmployee ?? 0.0,
                    isDark,
                    isDeduction: true,
                  ),
                  _thinDivider(isDark),
                  _amountRow(
                    'PERKESO (SOCSO) Pekerja',
                    est?.socsoEmployee ?? 0.0,
                    isDark,
                    isDeduction: true,
                  ),
                  _thinDivider(isDark),
                  _amountRow(
                    'SIP (EIS) Pekerja',
                    est?.eisEmployee ?? 0.0,
                    isDark,
                    isDeduction: true,
                  ),
                  _thinDivider(isDark),
                  _amountRow(
                    'PCB / MTD (LHDN)',
                    est?.pcbTax ?? 0.0,
                    isDark,
                    isDeduction: true,
                  ),
                  if (_unpaidLeaveDays > 0 || unpaidDed > 0) ...[
                    _thinDivider(isDark),
                    _amountRow(
                      'Cuti Tanpa Gaji (${_unpaidLeaveDays.toStringAsFixed(1)} hari)',
                      unpaidDed,
                      isDark,
                      isDeduction: true,
                    ),
                  ],
                  _thinDivider(isDark),
                  _amountRow(
                    'Jumlah Potongan',
                    est?.totalEmployeeDeductions ?? 0.0,
                    isDark,
                    bold: true,
                    isDeduction: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Employer Contribution Info Card
            _sectionHeader('Caruman Statutori Majikan (Makluman)', isDark),
            const SizedBox(height: 10),
            _surfaceCard(
              isDark: isDark,
              child: Row(
                children: [
                  Expanded(
                    child: _miniStat(
                      'KWSP Majikan',
                      est?.epfEmployer ?? 0.0,
                      isDark,
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      'PERKESO',
                      est?.socsoEmployer ?? 0.0,
                      isDark,
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      'SIP (EIS)',
                      est?.eisEmployer ?? 0.0,
                      isDark,
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      'HRD Corp',
                      est?.hrdfEmployer ?? 0.0,
                      isDark,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Today's Commissions Log
            _sectionHeader('Komisen Servis Hari Ini', isDark),
            const SizedBox(height: 10),
            if (_commissionsToday.isEmpty)
              _surfaceCard(
                isDark: isDark,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedCoins01,
                        color: isDark ? Colors.white38 : Colors.black38,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Tiada komisen servis selesai hari ini.',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._commissionsToday.map((c) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF161624) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black12,
                    ),
                  ),
                  child: Row(
                    children: [
                      const HugeIcon(
                        icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                        color: Color(0xFF10B981),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c['service'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${c['time']} • Nilai Jualan: RM ${(c['price'] as double).toStringAsFixed(2)}',
                              style: TextStyle(
                                color: isDark ? Colors.white54 : Colors.black54,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '+RM ${(c['comm'] as double).toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF10B981),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTab(bool isDark) {
    if (_publishedPayslips.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadPayrollData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 60),
            Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedInvoice01,
                size: 52,
                color: isDark ? Colors.white24 : Colors.black26,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Tiada Slip Gaji Diterbitkan',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF1E293B),
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Slip gaji rasmi anda akan dipaparkan di sini secara automatik sebaik sahaja majikan meluluskan payroll bulanan dalam Ngam Business.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPayrollData,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        itemCount: _publishedPayslips.length,
        itemBuilder: (ctx, idx) =>
            _buildPayslipCard(_publishedPayslips[idx], isDark),
      ),
    );
  }

  Widget _buildPayslipCard(Map<String, dynamic> row, bool isDark) {
    final id = row['id']?.toString() ?? '';
    final month = (row['month'] as num?)?.toInt() ?? 0;
    final year = (row['year'] as num?)?.toInt() ?? DateTime.now().year;
    final monthLabel = (month >= 1 && month <= 12)
        ? '${_malayMonths[month]} $year'
        : '$month/$year';

    final ref = (row['payslip_ref'] as String?) ?? '';
    final status = (row['status'] as String? ?? 'approved').toLowerCase();
    final isPaid = status == 'paid';
    final netPay = (row['net_pay'] as num?)?.toDouble() ?? 0.0;
    final grossPay = (row['gross_pay'] as num?)?.toDouble() ?? 0.0;
    final totalDed = (row['total_deductions'] as num?)?.toDouble() ?? 0.0;
    final ackAt = row['acknowledged_at']?.toString();
    final isAck = ackAt != null && ackAt.isNotEmpty;
    final isExpanded = _expandedPayslipIds.contains(id);
    final isAcking = _acknowledgingIds.contains(id);
    final isDownloading = _downloadingIds.contains(id);

    final statusColor =
        isPaid ? const Color(0xFF10B981) : const Color(0xFF3B82F6);
    final statusText = isPaid ? 'DIBAYAR' : 'DILULUSKAN';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161624) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const HugeIcon(
                  icon: HugeIcons.strokeRoundedInvoice01,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      monthLabel,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (ref.isNotEmpty)
                      Text(
                        'Ruj: $ref',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Net / Gross / Deductions strip
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gaji Bersih',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'RM ${netPay.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF0F766E),
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Kasar: RM ${grossPay.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.black87,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Potongan: -RM ${totalDed.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Expandable itemized breakdown
          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedPayslipIds.remove(id);
                } else {
                  _expandedPayslipIds.add(id);
                }
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isExpanded ? 'Sembunyikan Pecahan' : 'Lihat Pecahan Lengkap',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  HugeIcon(
                    icon: isExpanded
                        ? HugeIcons.strokeRoundedArrowUp01
                        : HugeIcons.strokeRoundedArrowDown01,
                    color: AppColors.primary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),

          if (isExpanded) ...[
            _thinDivider(isDark),
            const SizedBox(height: 6),
            _amountRow('Gaji Pokok', _d(row['base_salary']), isDark),
            _amountRow('Elaun Tetap', _d(row['fixed_allowance']), isDark),
            _amountRow(
              'Kerja Lebih Masa (${_d(row['overtime_hours']).toStringAsFixed(1)} jam)',
              _d(row['overtime_pay']),
              isDark,
            ),
            _amountRow('Komisen Servis', _d(row['service_commission']), isDark),
            if (_d(row['product_commission']) > 0)
              _amountRow(
                  'Komisen Produk', _d(row['product_commission']), isDark),
            if (_d(row['bonus_or_allowance']) > 0)
              _amountRow(
                  'Bonus / Elaun Tambahan', _d(row['bonus_or_allowance']), isDark),
            if (_d(row['claims_reimbursement']) > 0)
              _amountRow(
                  'Tuntutan', _d(row['claims_reimbursement']), isDark),
            if (_d(row['tips_share']) > 0)
              _amountRow('Kongsi Tip', _d(row['tips_share']), isDark),
            _thinDivider(isDark),
            _amountRow('KWSP Pekerja', _d(row['epf_employee']), isDark,
                isDeduction: true),
            _amountRow('PERKESO Pekerja', _d(row['socso_employee']), isDark,
                isDeduction: true),
            _amountRow('SIP (EIS) Pekerja', _d(row['eis_employee']), isDark,
                isDeduction: true),
            _amountRow('PCB / MTD (LHDN)', _d(row['pcb_tax']), isDark,
                isDeduction: true),
            if (_d(row['unpaid_leave_deduction']) > 0)
              _amountRow(
                'Cuti Tanpa Gaji (${_d(row['unpaid_leave_days']).toStringAsFixed(1)} hari)',
                _d(row['unpaid_leave_deduction']),
                isDark,
                isDeduction: true,
              ),
            if (_d(row['penalty_or_deduction']) > 0)
              _amountRow('Potongan Lain', _d(row['penalty_or_deduction']), isDark,
                  isDeduction: true),
            _thinDivider(isDark),
            Text(
              'Caruman Majikan: KWSP RM ${_d(row['epf_employer']).toStringAsFixed(2)} • PERKESO RM ${_d(row['socso_employer']).toStringAsFixed(2)} • SIP RM ${_d(row['eis_employer']).toStringAsFixed(2)}',
              style: TextStyle(
                color: isDark ? Colors.white54 : Colors.black54,
                fontSize: 11,
              ),
            ),
            if ((row['payment_reference'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(
                'Rujukan Bayaran Bank: ${row['payment_reference']}',
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.black54,
                  fontSize: 11,
                ),
              ),
            ],
            const SizedBox(height: 8),
          ],

          // Acknowledgement badge if already confirmed
          if (isAck) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                    color: Color(0xFF10B981),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Disahkan diterima (${ackAt.length >= 10 ? ackAt.substring(0, 10) : ackAt})',
                      style: const TextStyle(
                        color: Color(0xFF059669),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Action buttons row
          Row(
            children: [
              if (!isAck) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isAcking ? null : () => _acknowledgePayslip(row),
                    icon: isAcking
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const HugeIcon(
                            icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                            color: Color(0xFF0F766E),
                            size: 16,
                          ),
                    label: const Text(
                      'Sahkan Terima',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F766E),
                      side: const BorderSide(color: Color(0xFF0F766E)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      isDownloading ? null : () => _downloadPayslipPdf(row),
                  icon: isDownloading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const HugeIcon(
                          icon: HugeIcons.strokeRoundedDownload04,
                          color: Colors.white,
                          size: 16,
                        ),
                  label: const Text(
                    'Muat Turun PDF',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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

  Widget _heroMetric(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        color: isDark ? Colors.white : const Color(0xFF1E293B),
        fontSize: 15,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _surfaceCard({required bool isDark, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161624) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black12,
        ),
      ),
      child: child,
    );
  }

  Widget _thinDivider(bool isDark) {
    return Divider(
      height: 16,
      color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
    );
  }

  Widget _amountRow(
    String label,
    double amount,
    bool isDark, {
    bool bold = false,
    bool isDeduction = false,
    Color? valueColor,
  }) {
    final prefix = isDeduction && amount > 0 ? '-RM ' : 'RM ';
    final color = valueColor ??
        (isDeduction && amount > 0
            ? const Color(0xFFDC2626)
            : (isDark ? Colors.white : Colors.black87));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black87,
                fontSize: 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            '$prefix${amount.toStringAsFixed(2)}',
            style: TextStyle(
              color: color,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, double amount, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? Colors.white54 : Colors.black54,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'RM ${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF1E293B),
            fontWeight: FontWeight.bold,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }

  double _d(dynamic v) => (v as num?)?.toDouble() ?? 0.0;
}
