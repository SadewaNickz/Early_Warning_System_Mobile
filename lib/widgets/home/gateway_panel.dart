import 'dart:async';
import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import '../../services/ews_data_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class GatewayPanel extends StatefulWidget {
  final String stationId;
  final String stationName;
  const GatewayPanel({super.key, required this.stationId, required this.stationName});

  @override
  State<GatewayPanel> createState() => _GatewayPanelState();
}

class _GatewayPanelState extends State<GatewayPanel> {
  final client = http.Client();
  Timer? timer;
  List<Map<String, dynamic>> rows = [];
  String message = 'Menghubungi gateway…';

  @override
  void initState() {
    super.initState();
    poll();
  }

  Future<void> poll() async {
    try {
      final uri = gatewayUri('/api/history', {
        'mode': gatewayMode,
        'node_id': widget.stationId,
        'limit': '30',
      });
      final response =
          await client.get(uri, headers: EwsDataService().authHeaders).timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) throw const FormatException();
      final records = (jsonDecode(response.body)['data'] as List)
          .cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        rows = records.reversed.toList();
        message = rows.isEmpty ? 'Belum ada pembacaan.' : '';
      });
    } catch (_) {
      if (mounted) setState(() => message = 'Gateway tidak dapat dihubungi.');
    } finally {
      if (mounted) timer = Timer(const Duration(seconds: 5), poll);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = rows.isEmpty ? null : rows.last;
    final time =
        last == null ? null : DateTime.parse(last['timestamp']).toLocal();
    final stale =
        time != null && DateTime.now().difference(time).inSeconds > 15;
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Gateway ${widget.stationName}',
                    style: Theme.of(context).textTheme.titleMedium),
                Text(
                    '${gatewayMode == 'SIMULATION' ? 'Mode Demo (data simulasi)' : 'Sensor lapangan'} · ${message.isNotEmpty ? message : stale ? 'Menunggu sampel baru' : 'Data terkini'}'),
                if (last != null && time != null) ...[
                  Text(
                      '${(last['water_level'] as num).toStringAsFixed(2)} m · ${last['status'] ?? 'Status belum tersedia'}'),
                  Text(
                      'Hujan per sampel ${last['rainfall']} mm · ${DateFormat('dd/MM/yyyy HH:mm:ss').format(time)}'),
                  const SizedBox(height: 12),
                  SizedBox(
                      height: 90,
                      child: LineChart(LineChartData(
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              for (var i = 0; i < rows.length; i++)
                                FlSpot(i.toDouble(),
                                    (rows[i]['water_level'] as num).toDouble())
                            ],
                            dotData: FlDotData(show: rows.length == 1),
                          )
                        ],
                      ))),
                ],
              ],
            )));
  }
}
