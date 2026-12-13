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
    const rainColor = Color(0xFF2563EB);
    final waterMax = (_computeMaxY() / 6).ceil() * 6.0;
    final rainMax = hourlySeries.fold<double>(40, (max, point) =>
        point.rainfallMm > max ? (point.rainfallMm / 40).ceil() * 40.0 : max);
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
                      'Tinggi air dan hujan per jam',
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      stationLabel,
                      style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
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
                  'Belum ada pengukuran pada rentang waktu ini.',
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
                  maxY: waterMax,
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots.map((spot) {
                        final point = hourlySeries[spot.spotIndex];
                        final isRain = spot.barIndex == 2;
                        return LineTooltipItem(
                          isRain ? '${point.rainfallMm.toStringAsFixed(1)} mm' : '${spot.y.toStringAsFixed(2)} m',
                          const TextStyle(color: Colors.white, fontSize: 11),
                        );
                      }).toList(),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: waterMax / 4,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AppTheme.borderSubtle,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 54,
                        interval: waterMax / 4,
                        getTitlesWidget: (val, _) => Text(
                          '${(val / waterMax * rainMax).toStringAsFixed(0)} mm',
                          style: const TextStyle(fontSize: 9, color: rainColor),
                        ),
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: waterMax / 4,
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
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < hourlySeries.length; i++)
                          FlSpot(i.toDouble(), hourlySeries[i].rainfallMm / rainMax * waterMax),
                      ],
                      color: rainColor,
                      barWidth: 1.8,
                      dotData: FlDotData(show: hourlySeries.length <= 2),
                    ),
                  ],
                ),
              ),
            ),
          if (hourlySeries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                _legendItem(AppTheme.brandGreen, 'Rata-rata tinggi air'),
                _legendItem(const Color(0xFFD97706), 'Tinggi air tertinggi per jam'),
                _legendItem(rainColor, 'Curah hujan'),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 2.5, color: color),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
      ],
    );
  }
}
