import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/report_model.dart';
import '../../theme/app_theme.dart';

class ReportSummarySection extends StatelessWidget {
  final ReportDataModel report;

  const ReportSummarySection({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final kpis = report.kpis;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 2x2 KPI Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.52,
          children: [
            _kpiCard(
              title: 'Tinggi air tertinggi',
              value: '${kpis.peakWaterLevel.toStringAsFixed(2)} m',
              subtitle: kpis.peakStationName,
              icon: Icons.trending_up_rounded,
              accent: AppTheme.warning,
            ),
            _kpiCard(
              title: 'Rata-rata tinggi air',
              value: '${kpis.avgWaterLevel.toStringAsFixed(2)} m',
              subtitle: '${kpis.totalSamples} pengukuran',
              icon: Icons.water_rounded,
              accent: AppTheme.brandGreen,
            ),
            _kpiCard(
              title: 'Total hujan',
              value: '${kpis.totalRainfallMm.toStringAsFixed(1)} mm',
              subtitle: 'Maks. sekali ukur ${kpis.maxSampleRainfallMm.toStringAsFixed(1)} mm',
              icon: Icons.cloud_outlined,
              accent: const Color(0xFF2563EB),
            ),
            _kpiCard(
              title: 'Perubahan kondisi',
              value: '${kpis.alarmEvents}',
              subtitle: kpis.alarmEvents > 0 ? 'Jumlah perubahan' : 'Tidak ada perubahan',
              icon: Icons.notifications_active_outlined,
              accent: kpis.alarmEvents > 0 ? AppTheme.danger : AppTheme.safe,
            ),
          ],
        ),

        const SizedBox(height: 14),

        if (report.stations.isNotEmpty) ...[
          Text('Total curah hujan hari ini', style: Theme.of(context).textTheme.titleSmall),
          for (final station in report.stations)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(station.name),
              subtitle: Text(station.todayRainFromWib != null && station.todayRainToWib != null
                  ? '${station.todayRainfallMm.toStringAsFixed(1)} mm\n'
                    'Pembacaan pukul ${station.todayRainFromWib}–${station.todayRainToWib} WIB'
                  : 'Jam pembacaan belum tersedia.'),
            ),
          const SizedBox(height: 14),
        ],

        // Per-station summary table card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ringkasan tiap lokasi',
                style: GoogleFonts.manrope(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Periode ${report.periodHours} jam • ${report.stations.length} titik pantau',
                style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 10),
              ...report.stations.map((st) => _stationRow(st)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: 16, color: accent),
            ],
          ),
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: accent,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _stationRow(ReportStationSummary st) {
    final color = _statusColor(st.latestStatus);
    final bg = _statusBg(st.latestStatus);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  st.name,
                  style: GoogleFonts.manrope(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${st.latestStatus}',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _miniStat('Terakhir', '${st.latestWaterLevel.toStringAsFixed(2)} m'),
              _miniStat('Rentang', '${st.minWaterLevel.toStringAsFixed(2)}–${st.maxWaterLevel.toStringAsFixed(2)} m'),
              _miniStat('Batas air', '${st.limit.toStringAsFixed(1)} m'),
              _miniStat('Hujan', '${st.periodRainfallMm.toStringAsFixed(1)} mm'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 9, color: AppTheme.textMuted)),
        Text(
          val,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Bahaya':
      case 'AWAS':
        return AppTheme.danger;
      case 'Mendekati batas':
      case 'SIAGA':
      case 'WASPADA':
        return AppTheme.warning;
      case 'Aman':
      case 'NORMAL':
        return AppTheme.safe;
      default:
        return AppTheme.offline;
    }
  }

  Color _statusBg(String status) {
    switch (status) {
      case 'Bahaya':
      case 'AWAS':
        return AppTheme.dangerBg;
      case 'Mendekati batas':
      case 'SIAGA':
      case 'WASPADA':
        return AppTheme.warningBg;
      case 'Aman':
      case 'NORMAL':
        return AppTheme.safeBg;
      default:
        return AppTheme.offlineBg;
    }
  }
}
