package com.ptries.ews.ews_mobile

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.ptries.ews/downloads"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gitacantik/alerts")
            .setMethodCallHandler { call, result ->
                val service = Intent(this, RiverMonitor::class.java)
                when (call.method) {
                    "start" -> {
                        service.putExtra("settings", call.arguments as String)
                        androidx.core.content.ContextCompat.startForegroundService(this, service)
                        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)
                            != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                            requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 401)
                        }
                    }
                    "stop" -> stopService(service)
                    "limits" -> getSharedPreferences("river", MODE_PRIVATE).edit()
                        .putString("limits", call.arguments as String).apply()
                    else -> { result.notImplemented(); return@setMethodCallHandler }
                }
                result.success(null)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName")
                        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                        if (bytes == null || fileName.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "File bytes atau nama file kosong.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val saved = saveFileToDownloads(bytes, fileName, mimeType)
                            result.success(saved)
                        } catch (e: Exception) {
                            result.error("SAVE_FAILED", e.message ?: "Gagal menyimpan file.", null)
                        }
                    }

                    "openDownloadedFile" -> {
                        val target = call.argument<String>("target")
                        val mimeType = call.argument<String>("mimeType") ?: "*/*"
                        if (target.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        result.success(openFile(target, mimeType))
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun saveFileToDownloads(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
    ): Map<String, String> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Tidak dapat membuat entri di folder Download.")
            try {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IllegalStateException("Gagal membuka stream penulisan file.")
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                return mapOf(
                    "target" to uri.toString(),
                    "displayPath" to "Download/$fileName",
                )
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        }

        val publicDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val targetFile = try {
            if (!publicDir.exists()) publicDir.mkdirs()
            val candidate = File(publicDir, fileName)
            candidate.writeBytes(bytes)
            candidate
        } catch (_: Exception) {
            val fallbackDir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
            if (!fallbackDir.exists()) fallbackDir.mkdirs()
            val fallbackFile = File(fallbackDir, fileName)
            fallbackFile.writeBytes(bytes)
            fallbackFile
        }
        return mapOf(
            "target" to targetFile.absolutePath,
            "displayPath" to targetFile.absolutePath,
        )
    }

    private fun openFile(target: String, mimeType: String): Boolean {
        return try {
            val uri = if (target.startsWith("content://")) {
                Uri.parse(target)
            } else {
                FileProvider.getUriForFile(
                    this,
                    "${applicationContext.packageName}.fileprovider",
                    File(target),
                )
            }
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mimeType)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: Exception) {
            false
        }
    }
}
