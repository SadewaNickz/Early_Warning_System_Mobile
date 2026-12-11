import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'report_download_service.dart';

const _channel = MethodChannel('com.ptries.ews/downloads');

Future<ReportDownloadResult> saveReportImpl({
  required Uint8List bytes,
  required String filename,
  required String mimeType,
}) async {
  if (Platform.isAndroid) {
    final res = await _channel.invokeMapMethod<String, dynamic>('saveToDownloads', {
      'bytes': bytes,
      'fileName': filename,
      'mimeType': mimeType,
    });
    final displayPath = (res?['displayPath'] ?? 'Download/$filename').toString();
    final target = res?['target']?.toString();
    return ReportDownloadResult(
      displayPath: displayPath,
      openTarget: target,
      mimeType: mimeType,
      canOpen: target != null && target.isNotEmpty,
    );
  }

  Directory? targetDir;
  try {
    targetDir = await getDownloadsDirectory();
  } catch (_) {}
  targetDir ??= await getApplicationDocumentsDirectory();

  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }
  final separator = Platform.pathSeparator;
  final file = File('${targetDir.path}$separator$filename');
  await file.writeAsBytes(bytes, flush: true);

  return ReportDownloadResult(
    displayPath: file.path,
    openTarget: file.path,
    mimeType: mimeType,
    canOpen: Platform.isWindows || Platform.isMacOS || Platform.isLinux,
  );
}

Future<bool> openReportImpl(ReportDownloadResult result) async {
  final target = result.openTarget;
  if (target == null || target.isEmpty) return false;
  if (Platform.isAndroid) {
    try {
      final opened = await _channel.invokeMethod<bool>('openDownloadedFile', {
        'target': target,
        'mimeType': result.mimeType,
      });
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }
  if (Platform.isWindows) {
    await Process.run('cmd', ['/c', 'start', '', target]);
    return true;
  }
  if (Platform.isMacOS) {
    await Process.run('open', [target]);
    return true;
  }
  if (Platform.isLinux) {
    await Process.run('xdg-open', [target]);
    return true;
  }
  return false;
}
