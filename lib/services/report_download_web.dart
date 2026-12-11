import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;
import 'report_download_service.dart';

Future<ReportDownloadResult> saveReportImpl({
  required Uint8List bytes,
  required String filename,
  required String mimeType,
}) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
  anchor.href = url;
  anchor.download = filename;
  anchor.click();
  web.URL.revokeObjectURL(url);
  return ReportDownloadResult(
    displayPath: filename,
    openTarget: null,
    mimeType: mimeType,
    canOpen: false,
  );
}

Future<bool> openReportImpl(ReportDownloadResult result) async => false;
