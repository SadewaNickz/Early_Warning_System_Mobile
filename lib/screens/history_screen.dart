import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/log_model.dart';
import '../models/report_model.dart';
import '../services/ews_data_service.dart';
import '../services/report_download_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bouncing_button.dart';
import '../widgets/history/report_chart_card.dart';
import '../widgets/history/report_summary_section.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final EwsDataService _dataService = EwsDataService();
  final TextEditingController _searchController = TextEditingController();

  String? _selectedNodeId; // null = semua pos
  int _selectedHours = 24;
  String _selectedStatus = 'Semua status';
  String _searchFilter = '';
  int _activeLogTab = 0; // 0 = Log Telemetri, 1 = Riwayat Alarm

  ReportDataModel? _report;
  bool _isLoading = true;
  bool _isDownloading = false;
  String? _errorMessage;
  Timer? _searchDebounce;

  static const List<({String label, int hours})> _periodOptions = [
    (label: '6 jam', hours: 6),
    (label: '24 jam', hours: 24),
    (label: '3 hari', hours: 72),
    (label: '7 hari', hours: 168),
    (label: '30 hari', hours: 720),
  ];

  static const List<String> _statusOptions = [
    'Semua status',
    'Bahaya',
    'Mendekati batas',
    'Aman',
    'AWAS',
    'SIAGA',
    'WASPADA',
    'NORMAL',
  ];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadReport() async {
    if (!_dataService.isAuthenticated) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final report = await _dataService.fetchReportSummary(
        nodeId: _selectedNodeId,
        hours: _selectedHours,
        status: _selectedStatus,
        search: _searchFilter,
        limit: 150,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _downloadReport(String format) async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final payload = await _dataService.downloadReportFile(
        format: format,
        nodeId: _selectedNodeId,
        hours: _selectedHours,
        status: _selectedStatus,
        search: _searchFilter,
        limit: format == 'csv' ? 2000 : 200,
      );
      final saved = await ReportDownloadService.saveReport(
        bytes: payload.bytes,
        filename: payload.filename,
        mimeType: payload.mimeType,
      );
      if (!mounted) return;
      _showDownloadSuccessSnackBar(saved);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  void _showDownloadSuccessSnackBar(ReportDownloadResult saved) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Laporan berhasil diunduh',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
            ),
            const SizedBox(height: 2),
            Text(
              'Tersimpan di: ${saved.displayPath}',
              style: const TextStyle(fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        backgroundColor: const Color(0xFF138568),
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        action: saved.canOpen
            ? SnackBarAction(
                label: 'BUKA',
                textColor: Colors.white,
                onPressed: () async {
                  final ok = await ReportDownloadService.openReport(saved);
                  if (!ok && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'File tersimpan di ${saved.displayPath}. Buka melalui aplikasi File/PDF viewer.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              )
            : null,
      ),
    );
  }

  void _showDownloadSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final stationText = _selectedNodeId == null
            ? 'Semua Pos Sungai'
            : _dataService.stations
                .firstWhere(
                  (s) => s.id == _selectedNodeId,
                  orElse: () => _dataService.stations.first,
                )
                .name;
        final periodLabel = _periodOptions
            .firstWhere((p) => p.hours == _selectedHours)
            .label;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Unduh Laporan Database',
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$stationText • Periode $periodLabel • $_selectedStatus',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 16),
                _downloadOptionTile(
                  icon: Icons.picture_as_pdf_rounded,
                  iconColor: AppTheme.danger,
                  iconBg: AppTheme.dangerBg,
                  title: 'Laporan Rapi (PDF A4)',
                  subtitle: 'Ringkasan KPI, statistik per pos, tabel log & riwayat alarm.',
                  onTap: () {
                    Navigator.pop(ctx);
                    _downloadReport('pdf');
                  },
                ),
                const SizedBox(height: 10),
                _downloadOptionTile(
                  icon: Icons.table_chart_rounded,
                  iconColor: AppTheme.brandGreen,
                  iconBg: AppTheme.brandGreenLight,
                  title: 'Data Mentah Spreadsheet (CSV)',
                  subtitle: 'Ekspor hingga 2.000 rekaman database siap buka di Excel.',
                  onTap: () {
                    Navigator.pop(ctx);
                    _downloadReport('csv');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _downloadOptionTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return BouncingButton(
      scaleFactor: 0.97,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FBFA),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.download_rounded, color: AppTheme.brandGreen, size: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stations = _dataService.stations;
    final stationLabel = _selectedNodeId == null
        ? 'Semua Pos Sungai'
        : stations
            .firstWhere(
              (s) => s.id == _selectedNodeId,
              orElse: () => stations.first,
            )
            .name;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.border, height: 1),
        ),
        title: Text(
          'Riwayat & Laporan',
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textPrimary, size: 21),
            tooltip: 'Muat ulang dari database',
            onPressed: _isLoading ? null : _loadReport,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: BouncingButton(
              scaleFactor: 0.94,
              onTap: _isDownloading ? null : _showDownloadSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.brandGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isDownloading)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else
                      const Icon(Icons.download_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      _isDownloading ? 'Mengunduh' : 'Unduh',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.brandGreen,
        backgroundColor: Colors.white,
        onRefresh: _loadReport,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // 1. Filter Controls Card
            _buildFilterCard(),

            const SizedBox(height: 12),

            // 2. Quick Download & Database Source Banner
            _buildDatabaseBanner(),

            const SizedBox(height: 12),

            if (_isLoading && _report == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(color: AppTheme.brandGreen),
                      SizedBox(height: 12),
                      Text(
                        'Memuat laporan dari database...',
                        style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              )
            else if (_errorMessage != null && _report == null)
              _buildErrorCard()
            else if (_report != null) ...[
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: LinearProgressIndicator(
                    color: AppTheme.brandGreen,
                    backgroundColor: AppTheme.brandGreenLight,
                    minHeight: 2.5,
                  ),
                ),

              // 3. KPI Grid & Per-Station Summary
              ReportSummarySection(report: _report!),

              const SizedBox(height: 14),

              // 4. Hourly Aggregated Trend Chart
              ReportChartCard(
                hourlySeries: _report!.hourlySeries,
                stationLabel: stationLabel,
              ),

              const SizedBox(height: 14),

              // 5. Log Telemetri vs Riwayat Alarm Switcher
              _buildRecordTabs(_report!),

              const SizedBox(height: 10),

              if (_activeLogTab == 0)
                ..._buildTelemetryLogCards(_report!.logs)
              else
                ..._buildAlarmCards(_report!.alarms),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterCard() {
    final stations = _dataService.stations;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pos Sungai Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FBFA),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: _selectedNodeId,
                isExpanded: true,
                dropdownColor: Colors.white,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.textMuted),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Semua Pos Sungai (3 Stasiun)',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                    ),
                  ),
                  ...stations.map(
                    (s) => DropdownMenuItem<String?>(
                      value: s.id,
                      child: Text(
                        '${s.name} (${s.id})',
                        style: const TextStyle(fontSize: 12.5, color: AppTheme.textPrimary),
                      ),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() => _selectedNodeId = val);
                  _loadReport();
                },
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Periode Chips
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _periodOptions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final opt = _periodOptions[idx];
                final sel = _selectedHours == opt.hours;
                return _chipButton(
                  label: opt.label,
                  selected: sel,
                  onTap: () {
                    setState(() => _selectedHours = opt.hours);
                    _loadReport();
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Status Chips
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _statusOptions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final st = _statusOptions[idx];
                final sel = _selectedStatus == st;
                return _chipButton(
                  label: st,
                  selected: sel,
                  onTap: () {
                    setState(() => _selectedStatus = st);
                    _loadReport();
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          // Search Field
          TextField(
            controller: _searchController,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12.5),
            decoration: InputDecoration(
              hintText: 'Cari waktu, pos sungai, atau status...',
              hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
              prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textMuted, size: 19),
              suffixIcon: _searchFilter.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18, color: AppTheme.textMuted),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchFilter = '');
                        _loadReport();
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF9FBFA),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.brandGreen),
              ),
            ),
            onChanged: (val) {
              setState(() => _searchFilter = val);
              _searchDebounce?.cancel();
              _searchDebounce = Timer(const Duration(milliseconds: 400), _loadReport);
            },
          ),
        ],
      ),
    );
  }

  Widget _chipButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return BouncingButton(
      scaleFactor: 0.92,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.brandGreenLight : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? const Color(0xFFC8E6D9) : AppTheme.border,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppTheme.brandGreen : AppTheme.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildDatabaseBanner() {
    final rangeText = _report == null
        ? 'Sinkronisasi data telemetri langsung dari database SQLite gateway.'
        : '${_report!.fromWib} - ${_report!.toWib}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.brandGreenLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFC8E6D9)),
      ),
      child: Row(
        children: [
          const Icon(Icons.storage_rounded, color: AppTheme.brandGreen, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Data Langsung Database SQLite',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.brandGreenDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  rangeText,
                  style: const TextStyle(fontSize: 10, color: AppTheme.brandGreenDark),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.brandGreenDark,
              side: const BorderSide(color: AppTheme.brandGreen),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
            ),
            onPressed: _isDownloading ? null : () => _downloadReport('pdf'),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
            label: const Text(
              'PDF',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 6),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.brandGreenDark,
              side: const BorderSide(color: AppTheme.brandGreen),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
            ),
            onPressed: _isDownloading ? null : () => _downloadReport('csv'),
            icon: const Icon(Icons.table_chart_outlined, size: 15),
            label: const Text(
              'CSV',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.dangerBorder),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppTheme.danger, size: 34),
          const SizedBox(height: 8),
          Text(
            _errorMessage ?? 'Gagal memuat data laporan.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandGreen,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _loadReport,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordTabs(ReportDataModel report) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF2EF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tabButton(
              label: 'Log Telemetri (${report.logs.length})',
              selected: _activeLogTab == 0,
              onTap: () => setState(() => _activeLogTab = 0),
            ),
          ),
          Expanded(
            child: _tabButton(
              label: 'Riwayat Alarm (${report.alarms.length})',
              selected: _activeLogTab == 1,
              onTap: () => setState(() => _activeLogTab = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppTheme.brandGreen : AppTheme.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTelemetryLogCards(List<LogModel> logs) {
    if (logs.isEmpty) {
      return [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border),
          ),
          child: const Center(
            child: Text(
              'Tidak ada log telemetri yang cocok dengan filter.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ),
        ),
      ];
    }

    return logs.map((log) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  log.id,
                  style: const TextStyle(
                    color: AppTheme.brandGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  log.time,
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 10.5),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.stationName,
                        style: GoogleFonts.manrope(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${log.area} • Gateway: ${log.gatewayStatus}',
                        style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: log.statusBackgroundColor,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: log.statusBorderColor),
                  ),
                  child: Text(
                    log.status,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: log.statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7FAF8),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Text('TMA: ', style: TextStyle(fontSize: 10.5, color: AppTheme.textMuted)),
                      Text(
                        '${log.height.toStringAsFixed(2)} m',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(log.deltaIcon, size: 12, color: log.deltaColor),
                      Text(
                        log.delta,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: log.deltaColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7FAF8),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_outlined, size: 13, color: Color(0xFF2563EB)),
                      const SizedBox(width: 4),
                      Text(
                        '+${log.rainHour.toStringAsFixed(1)} mm',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFBFB),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_outlined, size: 14, color: Color(0xFF87968D)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      log.action,
                      style: const TextStyle(fontSize: 10.5, color: AppTheme.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildAlarmCards(List<ReportAlarmEvent> alarms) {
    if (alarms.isEmpty) {
      return [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border),
          ),
          child: const Center(
            child: Text(
              'Tidak ada perubahan status alarm pada periode ini.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ),
        ),
      ];
    }

    return alarms.map((ev) {
      final isAwas = ev.newStatus == 'AWAS';
      final color = isAwas
          ? AppTheme.danger
          : (ev.newStatus == 'SIAGA' || ev.newStatus == 'WASPADA'
              ? AppTheme.warning
              : AppTheme.safe);
      final bg = isAwas
          ? AppTheme.dangerBg
          : (ev.newStatus == 'SIAGA' || ev.newStatus == 'WASPADA'
              ? AppTheme.warningBg
              : AppTheme.safeBg);

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.notifications_active_rounded, color: color, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ev.stationName,
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${ev.previousStatus} -> ${ev.newStatus} • TMA ${ev.waterLevel.toStringAsFixed(2)} m',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ev.formattedTime,
                    style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}
