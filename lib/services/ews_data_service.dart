import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/station_model.dart';
import '../models/log_model.dart';
import '../models/user_model.dart';

const gatewayMode = String.fromEnvironment('EWS_MODE', defaultValue: 'SIMULATION');

Uri gatewayUri(String path, Map<String, String> query) {
  const configured = String.fromEnvironment('EWS_API_URL');
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final base = configured.isNotEmpty ? configured : 'http://${android ? '10.0.2.2' : 'localhost'}:8000';
  return Uri.parse(base).resolve(path).replace(queryParameters: query);
}

class EwsDataService extends ChangeNotifier {
  // Singleton pattern for easy global access
  static final EwsDataService _instance = EwsDataService._internal();
  factory EwsDataService() => _instance;
  EwsDataService._internal();

  late UserModel currentUser;
  String? _token;
  bool get isAuthenticated => _token != null;
  Map<String, String> get authHeaders => {'Authorization': 'Bearer ${_token ?? ''}'};

  Future<String?> login(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) return 'ID dan kata sandi wajib diisi.';
    try {
      final response = await http.post(gatewayUri('/api/auth/login', {}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username.trim(), 'password': password}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 401) return 'ID atau kata sandi salah.';
      if (response.statusCode != 200) return 'Login gagal. Periksa isian atau gateway.';
      final data = jsonDecode(response.body);
      final user = data['user'];
      currentUser = UserModel(id: user['id'], name: user['name'], role: user['role'], agency: user['agency'], initials: user['initials']);
      _token = data['token'] as String;
    } catch (_) {
      return 'Gateway tidak dapat dihubungi.';
    }
    refreshData();
    notifyListeners();
    return null;
  }

  void logout() {
    final headers = authHeaders;
    _token = null;
    unawaited(_revoke(headers));
    _rainTimer?.cancel();
    for (var i = 0; i < _stations.length; i++) {
      _stations[i] = _stations[i].copyWith(clearRain: true);
    }
    notifyListeners();
  }

  // Base Stations (sama persis dengan EWS-WEB)
  final List<StationModel> _stations = [
    const StationModel(
      id: 'ST-BUGANGAN',
      name: 'Sungai Bugangan',
      area: 'ST-BUGANGAN',
      height: 2.35,
      limit: 4.5,
      online: true,
    ),
    const StationModel(
      id: 'ST-TRIMULYO',
      name: 'Sungai Trimulyo',
      area: 'ST-TRIMULYO',
      height: 3.82,
      limit: 4.5,
      online: true,
    ),
    const StationModel(
      id: 'ST-AHMAD-DAHLAN',
      name: 'Sungai Ahmad Dahlan',
      area: 'ST-AHMAD-DAHLAN',
      height: 1.85,
      limit: 4.0,
      online: true,
    ),
  ];

  List<StationModel> get stations => _stations;

  // Hourly base series for trend chart
  final List<double> baseSeries = const [
    1.65, 1.72, 1.68, 1.78, 1.82, 1.76, 1.93, 2.08, 2.03, 2.17, 2.12, 2.23, 2.29, 2.22, 2.35,
  ];

  // Historical Logs (sama persis dengan EWS-WEB)
  final List<LogModel> historicalLogs = const [
    LogModel(
      id: 'LOG-8891',
      time: '05 Okt 2026, 10:00 WIB',
      stationIndex: 1,
      stationName: 'Sungai Trimulyo',
      area: 'ST-TRIMULYO',
      height: 3.82,
      delta: '+0,12 m',
      deltaType: 'up',
      rainHour: 14.2,
      rainTotal: 28.0,
      limit: 4.5,
      status: 'Mendekati batas',
      action: 'Notifikasi Alarm Siaga Dikirim • Pemantauan Diintensifkan',
    ),
    LogModel(
      id: 'LOG-8890',
      time: '05 Okt 2026, 09:00 WIB',
      stationIndex: 1,
      stationName: 'Sungai Trimulyo',
      area: 'ST-TRIMULYO',
      height: 3.70,
      delta: '+0,15 m',
      deltaType: 'up',
      rainHour: 18.0,
      rainTotal: 25.0,
      limit: 4.5,
      status: 'Mendekati batas',
      action: 'Pintu Air DPU Siaga • Petugas Standby',
    ),
    LogModel(
      id: 'LOG-8889',
      time: '05 Okt 2026, 08:30 WIB',
      stationIndex: 0,
      stationName: 'Sungai Bugangan',
      area: 'ST-BUGANGAN',
      height: 2.35,
      delta: '+0,05 m',
      deltaType: 'up',
      rainHour: 6.0,
      rainTotal: 12.0,
      limit: 4.5,
      status: 'Aman',
      action: 'Normal • Aliran Terkendali',
    ),
    LogModel(
      id: 'LOG-8887',
      time: '05 Okt 2026, 07:00 WIB',
      stationIndex: 2,
      stationName: 'Sungai Ahmad Dahlan',
      area: 'ST-AHMAD-DAHLAN',
      height: 1.85,
      delta: '+0,02 m',
      deltaType: 'up',
      rainHour: 4.0,
      rainTotal: 8.0,
      limit: 4.0,
      status: 'Aman',
      action: 'Normal • Pengukuran Rutin',
    ),
    LogModel(
      id: 'LOG-8884',
      time: '05 Okt 2026, 04:00 WIB',
      stationIndex: 1,
      stationName: 'Sungai Trimulyo',
      area: 'ST-TRIMULYO',
      height: 3.55,
      delta: '+0,20 m',
      deltaType: 'up',
      rainHour: 22.5,
      rainTotal: 20.0,
      limit: 4.5,
      status: 'Aman',
      action: 'Hujan Intensitas Lebat Terdeteksi',
    ),
  ];

  // Helper getters
  int get dangerCount => _stations.where((s) => s.computedStatus == 'Bahaya').length;
  int get warningCount => _stations.where((s) => s.computedStatus == 'Mendekati batas').length;
  int get safeCount => _stations.where((s) => s.computedStatus == 'Aman').length;
  int get offlineCount => _stations.where((s) => !s.online).length;
  int get onlineCount => _stations.where((s) => s.online).length;

  List<StationModel> get alertStations =>
      _stations.where((s) => s.computedStatus == 'Bahaya' || s.computedStatus == 'Mendekati batas').toList();

  // Methods
  void updateStationLimit(int index, double newLimit) {
    if (index >= 0 && index < _stations.length) {
      _stations[index] = _stations[index].copyWith(limit: newLimit);
      notifyListeners();
    }
  }

  Future<void> _revoke(Map<String, String> headers) async {
    try {
      await http.post(gatewayUri('/api/auth/logout', {}), headers: headers).timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Timer? _rainTimer;
  bool _loadingRain = false;

  Future<void> refreshData() async {
    if (!isAuthenticated || _loadingRain) return;
    _loadingRain = true;
    _rainTimer?.cancel();
    final session = _token;
    Map<String, dynamic> totals = {};
    final Map<String, double> latestHeights = {};
    try {
      final rainFuture = http
          .get(gatewayUri('/api/rainfall/today', {'mode': gatewayMode}), headers: authHeaders)
          .timeout(const Duration(seconds: 5))
          .then((response) {
            if (response.statusCode == 401 && session == _token) logout();
            if (response.statusCode == 200) {
              final decoded = jsonDecode(response.body);
              if (decoded is Map<String, dynamic> && decoded['totals'] is Map) {
                totals = Map<String, dynamic>.from(decoded['totals'] as Map);
              }
            }
          })
          .catchError((_) {});

      final latestFutures = _stations.map((station) async {
        try {
          final uri = gatewayUri('/api/latest', {
            'mode': gatewayMode,
            'node_id': station.id,
          });
          final response = await http.get(uri, headers: authHeaders).timeout(const Duration(seconds: 5));
          if (response.statusCode == 200) {
            final decoded = jsonDecode(response.body);
            if (decoded is Map<String, dynamic>) {
              final level = decoded['water_level'];
              if (level is num) {
                latestHeights[station.id] = level.toDouble();
              }
            }
          }
        } catch (_) {
          // Keep existing water level when latest reading is unavailable.
        }
      });

      await Future.wait([rainFuture, ...latestFutures]);
    } finally {
      _loadingRain = false;
    }
    if (!isAuthenticated) return;
    for (var i = 0; i < _stations.length; i++) {
      final id = _stations[i].id;
      final rawRain = totals[id];
      final rain = rawRain is num ? rawRain.toDouble() : null;
      _stations[i] = _stations[i].copyWith(
        height: latestHeights[id],
        rain: rain,
        clearRain: rain == null,
      );
    }
    _rainTimer = Timer(const Duration(seconds: 5), refreshData);
    notifyListeners();
  }

  // Generate chart data series based on station
  List<Map<String, dynamic>> getChartDataForStation(StationModel station, String range) {
    return List.generate(baseSeries.length, (index) {
      final hour = range == '6 jam' ? (4 + index / 3).floor() : (index * 1.6).floor();
      final timeStr = '${hour.toString().padLeft(2, '0')}:00';
      final val = double.parse((baseSeries[index] + station.height - 2.35).toStringAsFixed(2));
      return {
        'time': timeStr,
        'water': val < 0.2 ? 0.2 : val,
      };
    });
  }
}
