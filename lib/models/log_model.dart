import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Model representasi data riwayat log telemetri pemantauan sungai.
/// Diisi langsung dari database SQLite melalui endpoint `/api/reports/summary`.
class LogModel {
  final String id;
  final String nodeId;
  final String time;
  final int stationIndex;
  final String stationName;
  final String area;
  final double height;
  final double deltaValue;
  final String delta;
  final String deltaType;
  final double rainHour;
  final double rainTotal;
  final double limit;
  final String gatewayStatus;
  final String status;
  final String mode;
  final String action;

  const LogModel({
    required this.id,
    this.nodeId = '',
    required this.time,
    required this.stationIndex,
    required this.stationName,
    required this.area,
    required this.height,
    this.deltaValue = 0.0,
    required this.delta,
    required this.deltaType,
    required this.rainHour,
    required this.rainTotal,
    required this.limit,
    this.gatewayStatus = 'NORMAL',
    required this.status,
    this.mode = 'SIMULATION',
    required this.action,
  });

  factory LogModel.fromJson(Map<String, dynamic> json) {
    final nodeId = (json['node_id'] ?? '').toString();
    final stationIndex = switch (nodeId) {
      'ST-BUGANGAN' => 0,
      'ST-TRIMULYO' => 1,
      'ST-AHMAD-DAHLAN' => 2,
      _ => 0,
    };
    return LogModel(
      id: (json['id'] ?? '').toString(),
      nodeId: nodeId,
      time: (json['formatted_time'] ?? json['timestamp'] ?? '-').toString(),
      stationIndex: stationIndex,
      stationName: (json['station_name'] ?? nodeId).toString(),
      area: nodeId,
      height: (json['water_level'] as num?)?.toDouble() ?? 0.0,
      deltaValue: (json['delta_value'] as num?)?.toDouble() ?? 0.0,
      delta: (json['delta'] ?? '0,00 m').toString(),
      deltaType: (json['delta_type'] ?? 'steady').toString(),
      rainHour: (json['rainfall'] as num?)?.toDouble() ?? 0.0,
      rainTotal: (json['rain_total'] as num?)?.toDouble() ?? 0.0,
      limit: (json['limit'] as num?)?.toDouble() ?? 4.5,
      gatewayStatus: (json['gateway_status'] ?? 'NORMAL').toString(),
      status: (json['status'] ?? 'Aman').toString(),
      mode: (json['mode'] ?? 'SIMULATION').toString(),
      action: (json['action'] ?? '-').toString(),
    );
  }

  Color get statusColor {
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

  Color get statusBackgroundColor {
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

  Color get statusBorderColor {
    switch (status) {
      case 'Bahaya':
      case 'AWAS':
        return AppTheme.dangerBorder;
      case 'Mendekati batas':
      case 'SIAGA':
      case 'WASPADA':
        return AppTheme.warningBorder;
      case 'Aman':
      case 'NORMAL':
        return AppTheme.safeBorder;
      default:
        return AppTheme.offlineBorder;
    }
  }

  IconData get deltaIcon {
    switch (deltaType) {
      case 'up':
        return Icons.arrow_upward_rounded;
      case 'down':
        return Icons.arrow_downward_rounded;
      default:
        return Icons.remove_rounded;
    }
  }

  Color get deltaColor {
    switch (deltaType) {
      case 'up':
        return AppTheme.danger;
      case 'down':
        return AppTheme.safe;
      default:
        return AppTheme.textMuted;
    }
  }
}
