package com.example.talkie

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val filesChannel = "talkie/files"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, filesChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "saveToDownloads") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val bytes = call.argument<ByteArray>("bytes")
                val rawName = call.argument<String>("fileName") ?: "talkie_file"
                val mime = call.argument<String>("mime") ?: "application/octet-stream"
                val safeName = rawName.replace('/', '_').replace('\\', '_').trim()
                val fileName = if (safeName.isEmpty()) "talkie_file" else safeName

                if (bytes == null) {
                    result.error("INVALID_ARGUMENT", "Isi file kosong.", null)
                    return@setMethodCallHandler
                }

                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        val values = ContentValues().apply {
                            put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                            put(MediaStore.Downloads.MIME_TYPE, mime)
                            put(
                                MediaStore.Downloads.RELATIVE_PATH,
                                Environment.DIRECTORY_DOWNLOADS + "/Talkie"
                            )
                            put(MediaStore.Downloads.IS_PENDING, 1)
                        }

                        val resolver = contentResolver
                        val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
                        val uri = resolver.insert(collection, values)
                            ?: throw IllegalStateException("MediaStore tidak dapat membuat file.")

                        resolver.openOutputStream(uri)?.use { output ->
                            output.write(bytes)
                            output.flush()
                        } ?: throw IllegalStateException("Gagal membuka file tujuan.")

                        values.clear()
                        values.put(MediaStore.Downloads.IS_PENDING, 0)
                        resolver.update(uri, values, null, null)

                        result.success("Download/Talkie/$fileName")
                    } else {
                        @Suppress("DEPRECATION")
                        val downloads = Environment.getExternalStoragePublicDirectory(
                            Environment.DIRECTORY_DOWNLOADS
                        )
                        val directory = File(downloads, "Talkie")
                        if (!directory.exists()) {
                            directory.mkdirs()
                        }
                        val file = File(directory, fileName)
                        file.writeBytes(bytes)
                        result.success(file.absolutePath)
                    }
                } catch (e: Exception) {
                    result.error("SAVE_FAILED", e.message ?: "Gagal menyimpan file.", null)
                }
            }
    }
}
