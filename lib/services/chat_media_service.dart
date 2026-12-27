import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

Future<Uint8List?> readBytesFromMediaPath(String? path) async {
  final clean = path?.trim() ?? '';
  if (clean.isEmpty) return null;

  try {
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      final res = await http.get(Uri.parse(clean));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      }
      return null;
    }

    if (clean.startsWith('assets/')) {
      final data = await rootBundle.load(clean);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }

    if (kIsWeb) return null;

    final file = File(clean);
    if (await file.exists()) {
      return await file.readAsBytes();
    }
  } catch (e) {
    debugPrint('Talkie media read skipped: $e');
  }
  return null;
}

String guessMimeType(String fileName) {
  final clean = fileName.trim().toLowerCase();
  final dot = clean.lastIndexOf('.');
  final ext = dot >= 0 ? clean.substring(dot + 1) : '';
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    case 'gif':
      return 'image/gif';
    case 'mp4':
      return 'video/mp4';
    case 'mov':
      return 'video/quicktime';
    case 'webm':
      return 'video/webm';
    case 'm4v':
      return 'video/x-m4v';
    case '3gp':
      return 'video/3gpp';
    case 'mp3':
      return 'audio/mpeg';
    case 'wav':
      return 'audio/wav';
    case 'm4a':
      return 'audio/mp4';
    case 'ogg':
    case 'opus':
      return 'audio/ogg';
    case 'aac':
      return 'audio/aac';
    case 'flac':
      return 'audio/flac';
    case 'pdf':
      return 'application/pdf';
    case 'zip':
      return 'application/zip';
    case 'rar':
      return 'application/vnd.rar';
    case '7z':
      return 'application/x-7z-compressed';
    case 'txt':
      return 'text/plain';
    case 'doc':
      return 'application/msword';
    case 'docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    case 'xls':
      return 'application/vnd.ms-excel';
    case 'xlsx':
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    case 'ppt':
      return 'application/vnd.ms-powerpoint';
    case 'pptx':
      return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    default:
      return 'application/octet-stream';
  }
}

String sanitizeDownloadFileName(
  String fileName, {
  String fallback = 'talkie_file',
}) {
  var name = fileName.trim().replaceAll('\\', '/').split('/').last;
  name = name.replaceAll(RegExp(r'[<>:"|?*\x00-\x1F]'), '_');
  if (name.isEmpty || name == '.' || name == '..') {
    name = fallback;
  }
  return name;
}

Future<String> saveBytesToDevice({
  required Uint8List bytes,
  required String fileName,
  String? mimeType,
}) async {
  final safeName = sanitizeDownloadFileName(fileName);
  final mime = (mimeType == null || mimeType.trim().isEmpty)
      ? guessMimeType(safeName)
      : mimeType.trim();

  if (!kIsWeb && Platform.isAndroid) {
    try {
      final result = await const MethodChannel('talkie/files')
          .invokeMethod<String>('saveToDownloads', {
            'bytes': bytes,
            'fileName': safeName,
            'mime': mime,
          });
      if (result != null && result.trim().isNotEmpty) {
        return result.trim();
      }
    } catch (e) {
      debugPrint('Talkie MediaStore save skipped: $e');
    }
  }

  Directory? baseDir;
  if (!kIsWeb) {
    if (Platform.isAndroid) {
      try {
        baseDir = await getExternalStorageDirectory();
      } catch (_) {}
    } else {
      try {
        baseDir = await getDownloadsDirectory();
      } catch (_) {}
      try {
        baseDir ??= await getApplicationDocumentsDirectory();
      } catch (_) {}
    }
  }

  if (kIsWeb || baseDir == null) {
    throw StateError('Penyimpanan perangkat tidak tersedia.');
  }

  final sep = Platform.pathSeparator;
  final dir = Directory('${baseDir.path}${sep}Talkie');
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  final file = File('${dir.path}$sep$safeName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
