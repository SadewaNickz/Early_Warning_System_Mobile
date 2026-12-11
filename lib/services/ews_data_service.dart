import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/station_model.dart';
import '../models/log_model.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';

const gatewayMode = String.fromEnvironment('EWS_MODE', defaultValue: 'SIMULATION');
const _envApiUrl = String.fromEnvironment('EWS_API_URL');

Uri gatewayUri(String path, Map<String, String> query) {
  return EwsDataService().buildUri(path, query);
}

class EwsDataService extends ChangeNotifier {
  // Singleton pattern for easy global access
  static final EwsDataService _instance = EwsDataService._internal();
  factory EwsDataService() => _instance;
  EwsDataService._internal();

  late UserModel currentUser;
  String? _token;
  String? _customGatewayUrl;

  bool get isAuthenticated => _token != null;
  Map<String, String> get authHeaders => {'Authorization': 'Bearer ${_token ?? ''}'};

  String get defaultGatewayBaseUrl {
    if (_envApiUrl.isNotEmpty) return _envApiUrl.replaceAll(RegExp(r'/+$'), '');
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return 'http://${android ? '10.0.2.2' : 'localhost'}:8000';
  }

  String get gatewayBaseUrl => _customGatewayUrl ?? defaultGatewayBaseUrl;

  void setGatewayUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) {
      _customGatewayUrl = null;
    } else {
      final withScheme = trimmed.startsWith('http://') || trimmed.startsWith('https://')
          ? trimmed
          : 'http://$trimmed';
      _customGatewayUrl = withScheme.replaceAll(RegExp(r'/+$'), '');
    }
    notifyListeners();
  }

  Uri buildUri(String path, [Map<String, String> query = const {}]) {
    final baseUri = Uri.parse('$gatewayBaseUrl/');
    final resolved = baseUri.resolve(path.startsWith('/') ? path.substring(1) : path);
    if (query.isEmpty) return resolved;
    return resolved.replace(queryParameters: query);
  }

  Future<({bool ok, String message})> testGatewayConnection() async {
    try {
      final response = await http
          .get(buildUri('/api/health'))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final apiState = data['api'] ?? 'ONLINE';
        final dataState = data['data_status'] ?? '-';
        return (ok: true, message: 'Terhubung ($apiState • Data $dataState)');
      }
      return (ok: false, message: 'Server merespons HTTP ${response.statusCode}.');
    } catch (_) {
      return (
        ok: false,
        message: 'Tidak dapat terhubung ke $gatewayBaseUrl',
      );
    }
  }

  Future<String?> login(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) return 'ID dan kata sandi wajib diisi.';
    try {
      final response = await http.post(gatewayUri('/api/auth/login', {}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username.trim(), 'password': password}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 401) return 'ID atau kata sandi salah.';
      if (response.statusCode != 200) return 'Login gagal (HTTP ${response.statusCode}). Periksa gateway.';
      final data = jsonDecode(response.body);
      final user = data['user'];
      currentUser = UserModel(id: user['id'], name: user['name'], role: user['role'], agency: user['agency'], initials: user['initials']);
      _token = data['token'] as String;
    } catch (_) {
      return 'Gateway tidak dapat dihubungi ($gatewayBaseUrl). Jika pakai HP fisik, atur ke IP laptop (contoh http://192.168.8.139:8000).';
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

  // Hourly base fallback series for trend chart before DB history loads
  final List<double> baseSeries = const [
    1.65, 1.72, 1.68, 1.78, 1.82, 1.76, 1.93, 2.08, 2.03, 2.17, 2.12, 2.23, 2.29, 2.22, 2.35,
  ];

  // Historical Logs & chart cache populated from database API
  List<LogModel> _historicalLogs = const [];
  List<LogModel> get historicalLogs => _historicalLogs;
  final Map<String, List<Map<String, dynamic>>> _stationChartCache = {};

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

      final historyFutures = _stations.map((station) async {
        try {
          final uri = gatewayUri('/api/history', {
            'mode': gatewayMode,
            'node_id': station.id,
            'limit': '24',
          });
          final response = await http.get(uri, headers: authHeaders).timeout(const Duration(seconds: 5));
          if (response.statusCode == 200) {
            final decoded = jsonDecode(response.body);
            final rows = (decoded is Map<String, dynamic> ? decoded['data'] : null) as List?;
            if (rows != null && rows.isNotEmpty) {
              final ordered = rows.whereType<Map<String, dynamic>>().toList().reversed.toList();
              _stationChartCache[station.id] = ordered.map((r) {
                final ts = (r['timestamp'] ?? '').toString();
                final dt = DateTime.tryParse(ts)?.toLocal();
                final timeLabel = dt != null
                    ? '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
                    : '--:--';
                return {
                  'time': timeLabel,
                  'water': ((r['water_level'] as num?)?.toDouble() ?? station.height),
                };
              }).toList();
            }
          }
        } catch (_) {}
      });

      await Future.wait([rainFuture, ...latestFutures, ...historyFutures]);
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

  // Generate chart data series based on station (from DB history when available)
  List<Map<String, dynamic>> getChartDataForStation(StationModel station, String range) {
    final cached = _stationChartCache[station.id];
    if (cached != null && cached.length >= 2) {
      if (range == '6 jam' && cached.length > 12) {
        return cached.sublist(cached.length - 12);
      }
      return cached;
    }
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

  /// Mengambil ringkasan laporan & log langsung dari database SQLite gateway.
  Future<ReportDataModel> fetchReportSummary({
    String? nodeId,
    int hours = 24,
    String? status,
    String? search,
    int limit = 150,
  }) async {
    if (!isAuthenticated) {
      throw Exception('Sesi belum aktif. Silakan masuk kembali.');
    }
    final query = <String, String>{
      'mode': gatewayMode,
      'hours': hours.toString(),
      'limit': limit.toString(),
    };
    if (nodeId != null && nodeId.isNotEmpty) query['node_id'] = nodeId;
    if (status != null && status.isNotEmpty && status != 'Semua status') {
      query['status'] = status;
    }
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }

    final response = await http
        .get(gatewayUri('/api/reports/summary', query), headers: authHeaders)
        .timeout(const Duration(seconds: 12));

    if (response.statusCode == 401) {
      logout();
      throw Exception('Sesi berakhir. Silakan masuk kembali.');
    }
    if (response.statusCode != 200) {
      throw Exception('Gagal memuat laporan dari server (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final report = ReportDataModel.fromJson(decoded);
    _historicalLogs = report.logs;
    notifyListeners();
    return report;
  }

  /// Mengunduh file laporan (PDF atau CSV) langsung dari endpoint `/api/reports/export`.
  Future<({Uint8List bytes, String filename, String mimeType})> downloadReportFile({
    required String format,
    String? nodeId,
    int hours = 24,
    String? status,
    String? search,
    int limit = 1000,
  }) async {
    if (!isAuthenticated) {
      throw Exception('Sesi belum aktif. Silakan masuk kembali.');
    }
    final query = <String, String>{
      'format': format,
      'mode': gatewayMode,
      'hours': hours.toString(),
      'limit': limit.toString(),
    };
    if (nodeId != null && nodeId.isNotEmpty) query['node_id'] = nodeId;
    if (status != null && status.isNotEmpty && status != 'Semua status') {
      query['status'] = status;
    }
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }

    final response = await http
        .get(gatewayUri('/api/reports/export', query), headers: authHeaders)
        .timeout(const Duration(seconds: 25));

    if (response.statusCode == 401) {
      logout();
      throw Exception('Sesi berakhir. Silakan masuk kembali.');
    }
    if (response.statusCode != 200) {
      throw Exception('Gagal mengunduh laporan (${response.statusCode}).');
    }

    final disposition = response.headers['content-disposition'] ?? '';
    final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
    final ext = format == 'csv' ? 'csv' : 'pdf';
    final fallbackName =
        'Laporan-GITA-CANTIK-${(nodeId ?? 'semua-pos').toLowerCase()}-${DateTime.now().millisecondsSinceEpoch}.$ext';
    final filename = match?.group(1) ?? fallbackName;
    final mimeType = format == 'csv' ? 'text/csv' : 'application/pdf';

    return (
      bytes: response.bodyBytes,
      filename: filename,
      mimeType: mimeType,
    );
  }
}
