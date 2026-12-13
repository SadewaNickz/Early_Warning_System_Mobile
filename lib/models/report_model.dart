import 'log_model.dart';

class ReportKpiSummary {
  final int totalSamples;
  final double peakWaterLevel;
  final String? peakStationId;
  final String peakStationName;
  final String peakTimestamp;
  final double avgWaterLevel;
  final double totalRainfallMm;
  final double maxSampleRainfallMm;
  final int alarmEvents;
  final String latestSampleWib;

  const ReportKpiSummary({
    required this.totalSamples,
    required this.peakWaterLevel,
    this.peakStationId,
    required this.peakStationName,
    required this.peakTimestamp,
    required this.avgWaterLevel,
    required this.totalRainfallMm,
    required this.maxSampleRainfallMm,
    required this.alarmEvents,
    required this.latestSampleWib,
  });

  factory ReportKpiSummary.fromJson(Map<String, dynamic> json) {
    return ReportKpiSummary(
      totalSamples: (json['total_samples'] as num?)?.toInt() ?? 0,
      peakWaterLevel: (json['peak_water_level'] as num?)?.toDouble() ?? 0.0,
      peakStationId: json['peak_station_id']?.toString(),
      peakStationName: (json['peak_station_name'] ?? '-').toString(),
      peakTimestamp: (json['peak_timestamp'] ?? '-').toString(),
      avgWaterLevel: (json['avg_water_level'] as num?)?.toDouble() ?? 0.0,
      totalRainfallMm: (json['total_rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      maxSampleRainfallMm: (json['max_sample_rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      alarmEvents: (json['alarm_events'] as num?)?.toInt() ?? 0,
      latestSampleWib: (json['latest_sample_wib'] ?? '-').toString(),
    );
  }
}

class ReportStationSummary {
  final String nodeId;
  final String name;
  final double limit;
  final double latestWaterLevel;
  final String latestGatewayStatus;
  final String latestStatus;
  final double minWaterLevel;
  final double maxWaterLevel;
  final double avgWaterLevel;
  final double periodRainfallMm;
  final double todayRainfallMm;
  final String? todayRainFromWib;
  final String? todayRainToWib;
  final int sampleCount;
  final int alarmCount;

  const ReportStationSummary({
    required this.nodeId,
    required this.name,
    required this.limit,
    required this.latestWaterLevel,
    required this.latestGatewayStatus,
    required this.latestStatus,
    required this.minWaterLevel,
    required this.maxWaterLevel,
    required this.avgWaterLevel,
    required this.periodRainfallMm,
    required this.todayRainfallMm,
    this.todayRainFromWib,
    this.todayRainToWib,
    required this.sampleCount,
    required this.alarmCount,
  });

  factory ReportStationSummary.fromJson(Map<String, dynamic> json) {
    return ReportStationSummary(
      nodeId: (json['node_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      limit: (json['limit'] as num?)?.toDouble() ?? 4.5,
      latestWaterLevel: (json['latest_water_level'] as num?)?.toDouble() ?? 0.0,
      latestGatewayStatus: (json['latest_gateway_status'] ?? 'NORMAL').toString(),
      latestStatus: (json['latest_status'] ?? 'Aman').toString(),
      minWaterLevel: (json['min_water_level'] as num?)?.toDouble() ?? 0.0,
      maxWaterLevel: (json['max_water_level'] as num?)?.toDouble() ?? 0.0,
      avgWaterLevel: (json['avg_water_level'] as num?)?.toDouble() ?? 0.0,
      periodRainfallMm: (json['period_rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      todayRainfallMm: (json['today_rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      todayRainFromWib: json['today_rain_from_wib'] as String?,
      todayRainToWib: json['today_rain_to_wib'] as String?,
      sampleCount: (json['sample_count'] as num?)?.toInt() ?? 0,
      alarmCount: (json['alarm_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReportHourlyPoint {
  final String bucket;
  final String label;
  final String dateLabel;
  final double avgWaterLevel;
  final double maxWaterLevel;
  final double minWaterLevel;
  final double rainfallMm;
  final int samples;

  const ReportHourlyPoint({
    required this.bucket,
    required this.label,
    required this.dateLabel,
    required this.avgWaterLevel,
    required this.maxWaterLevel,
    required this.minWaterLevel,
    required this.rainfallMm,
    required this.samples,
  });

  factory ReportHourlyPoint.fromJson(Map<String, dynamic> json) {
    return ReportHourlyPoint(
      bucket: (json['bucket'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      dateLabel: (json['date_label'] ?? '').toString(),
      avgWaterLevel: (json['avg_water_level'] as num?)?.toDouble() ?? 0.0,
      maxWaterLevel: (json['max_water_level'] as num?)?.toDouble() ?? 0.0,
      minWaterLevel: (json['min_water_level'] as num?)?.toDouble() ?? 0.0,
      rainfallMm: (json['rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      samples: (json['samples'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReportAlarmEvent {
  final int id;
  final String nodeId;
  final String stationName;
  final String formattedTime;
  final String previousStatus;
  final String newStatus;
  final double waterLevel;
  final String mode;

  const ReportAlarmEvent({
    required this.id,
    required this.nodeId,
    required this.stationName,
    required this.formattedTime,
    required this.previousStatus,
    required this.newStatus,
    required this.waterLevel,
    required this.mode,
  });

  factory ReportAlarmEvent.fromJson(Map<String, dynamic> json) {
    return ReportAlarmEvent(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nodeId: (json['node_id'] ?? '').toString(),
      stationName: (json['station_name'] ?? '').toString(),
      formattedTime: (json['formatted_time'] ?? json['timestamp'] ?? '-').toString(),
      previousStatus: (json['previous_status'] ?? '-').toString(),
      newStatus: (json['new_status'] ?? 'NORMAL').toString(),
      waterLevel: (json['water_level'] as num?)?.toDouble() ?? 0.0,
      mode: (json['mode'] ?? 'SIMULATION').toString(),
    );
  }
}

class ReportDataModel {
  final String generatedAtWib;
  final String mode;
  final String? nodeId;
  final int periodHours;
  final String fromWib;
  final String toWib;
  final ReportKpiSummary kpis;
  final List<ReportStationSummary> stations;
  final List<ReportHourlyPoint> hourlySeries;
  final List<LogModel> logs;
  final List<ReportAlarmEvent> alarms;

  const ReportDataModel({
    required this.generatedAtWib,
    required this.mode,
    this.nodeId,
    required this.periodHours,
    required this.fromWib,
    required this.toWib,
    required this.kpis,
    required this.stations,
    required this.hourlySeries,
    required this.logs,
    required this.alarms,
  });

  factory ReportDataModel.fromJson(Map<String, dynamic> json) {
    final period = (json['period'] as Map<String, dynamic>?) ?? const {};
    final kpis = (json['kpis'] as Map<String, dynamic>?) ?? const {};
    final stationsList = (json['stations'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ReportStationSummary.fromJson)
        .toList();
    final hourlyList = (json['hourly_series'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ReportHourlyPoint.fromJson)
        .toList();
    final logsList = (json['logs'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(LogModel.fromJson)
        .toList();
    final alarmsList = (json['alarms'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ReportAlarmEvent.fromJson)
        .toList();

    return ReportDataModel(
      generatedAtWib: (json['generated_at_wib'] ?? '-').toString(),
      mode: (json['mode'] ?? 'SIMULATION').toString(),
      nodeId: json['node_id']?.toString(),
      periodHours: (period['hours'] as num?)?.toInt() ?? 24,
      fromWib: (period['from_wib'] ?? '-').toString(),
      toWib: (period['to_wib'] ?? '-').toString(),
      kpis: ReportKpiSummary.fromJson(kpis),
      stations: stationsList,
      hourlySeries: hourlyList,
      logs: logsList,
      alarms: alarmsList,
    );
  }
}
