import 'dart:typed_data';
import 'report_download_io.dart' if (dart.library.js_interop) 'report_download_web.dart' as impl;

class ReportDownloadResult {
  final String displayPath;
  final String? openTarget;
  final String mimeType;
  final bool canOpen;

  const ReportDownloadResult({
    required this.displayPath,
    this.openTarget,
    required this.mimeType,
    required this.canOpen,
  });
}

class ReportDownloadService {
  const ReportDownloadService._();

  static Future<ReportDownloadResult> saveReport({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) {
    return impl.saveReportImpl(
      bytes: bytes,
      filename: filename,
      mimeType: mimeType,
    );
  }

  static Future<bool> openReport(ReportDownloadResult result) {
    return impl.openReportImpl(result);
  }
}
