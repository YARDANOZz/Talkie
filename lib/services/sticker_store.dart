import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class StickerStore extends ChangeNotifier {
  static final StickerStore _instance = StickerStore._internal();
  static StickerStore get instance => _instance;

  StickerStore._internal();

  final List<String> _stickerPaths = [];
  bool _loaded = false;
  Future<void>? _loading;

  List<String> get stickerPaths => List.unmodifiable(_stickerPaths);
  bool get isLoaded => _loaded;

  Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _load();
  }

  Future<void> _load() async {
    try {
      if (!kIsWeb) {
        final dir = await _stickerDirectory();
        if (await dir.exists()) {
          final files =
              dir.listSync().whereType<File>().where((file) {
                final lower = file.path.toLowerCase();
                return lower.endsWith('.png') ||
                    lower.endsWith('.jpg') ||
                    lower.endsWith('.jpeg') ||
                    lower.endsWith('.webp');
              }).toList()..sort(
                (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
              );
          _stickerPaths
            ..clear()
            ..addAll(files.map((f) => f.path));
        }
      }
    } catch (e) {
      debugPrint('Talkie sticker load skipped: $e');
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<Directory> _stickerDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final sep = Platform.pathSeparator;
    final dir = Directory('${base.path}${sep}talkie_stickers');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String?> addStickerBytes(
    Uint8List bytes, {
    String extension = 'png',
  }) async {
    if (bytes.isEmpty) return null;
    final cleanExt = extension.replaceAll('.', '').toLowerCase();
    final ext = cleanExt.isEmpty ? 'png' : cleanExt;

    if (kIsWeb) {
      final path =
          'memory://talkie_sticker_${DateTime.now().microsecondsSinceEpoch}.$ext';
      _stickerPaths.insert(0, path);
      _loaded = true;
      notifyListeners();
      return path;
    }

    final dir = await _stickerDirectory();
    final file = File(
      '${dir.path}${Platform.pathSeparator}stiker_${DateTime.now().microsecondsSinceEpoch}.$ext',
    );
    await file.writeAsBytes(bytes, flush: true);
    _stickerPaths.insert(0, file.path);
    _loaded = true;
    notifyListeners();
    return file.path;
  }

  Future<void> deleteSticker(String path) async {
    _stickerPaths.remove(path);
    notifyListeners();
    if (kIsWeb || path.startsWith('memory://')) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Talkie sticker delete skipped: $e');
    }
  }
}
