import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/report_model.dart';
import '../../theme/app_theme.dart';

class ReportChartCard extends StatelessWidget {
  final List<ReportHourlyPoint> hourlySeries;
  final String stationLabel;

  const ReportChartCard({
    super.key,
    required this.hourlySeries,
    required this.stationLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tren TMA & Hujan Per Jam',
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      'Agregasi database • $stationLabel',
                      style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.brandGreenLight,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Text(
                  'SQLite Live',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hourlySeries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Belum ada titik data per jam pada periode ini.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ),
            )
          else
            SizedBox(
              height: 165,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: _computeMaxY(),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AppTheme.borderSubtle,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: 1.5,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toStringAsFixed(1)}m',
                          style: const TextStyle(fontSize: 9, color: AppTheme.textSubtle),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 20,
                        interval: hourlySeries.length > 6
                            ? (hourlySeries.length / 4).ceilToDouble()
                            : 1,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= hourlySeries.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            hourlySeries[idx].label,
                            style: const TextStyle(fontSize: 9, color: AppTheme.textSubtle),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < hourlySeries.length; i++)
                          FlSpot(i.toDouble(), hourlySeries[i].maxWaterLevel),
                      ],
                      isCurved: hourlySeries.length > 2,
                      curveSmoothness: 0.25,
                      color: const Color(0xFFD97706),
                      barWidth: 1.8,
                      dashArray: const [4, 3],
                      dotData: FlDotData(show: hourlySeries.length <= 2),
                    ),
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < hourlySeries.length; i++)
                          FlSpot(i.toDouble(), hourlySeries[i].avgWaterLevel),
                      ],
                      isCurved: hourlySeries.length > 2,
                      curveSmoothness: 0.25,
                      color: AppTheme.brandGreen,
                      barWidth: 2.3,
                      dotData: FlDotData(show: hourlySeries.length <= 2),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppTheme.brandGreen.withOpacity(0.18),
                            AppTheme.brandGreen.withOpacity(0.01),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (hourlySeries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                _legendItem(AppTheme.brandGreen, 'Rata-rata TMA'),
                const SizedBox(width: 14),
                _legendItem(const Color(0xFFD97706), 'Puncak TMA/jam'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  double _computeMaxY() {
    double highest = 5.0;
    for (final p in hourlySeries) {
      if (p.maxWaterLevel + 0.5 > highest) {
        highest = (p.maxWaterLevel + 0.5).ceilToDouble();
      }
    }
    return highest;
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(width: 12, height: 2.5, color: color),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
      ],
    );
  }
}
