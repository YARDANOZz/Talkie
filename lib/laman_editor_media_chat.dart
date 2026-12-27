// ignore_for_file: camel_case_types

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:talkie/services/sticker_store.dart';
import 'package:talkie/widgets/image_editor.dart';

class ChatImageFilterPreset {
  final String label;
  final List<double> previewMatrix;

  const ChatImageFilterPreset({
    required this.label,
    required this.previewMatrix,
  });
}

const List<ChatImageFilterPreset> chatImageFilterPresets = [
  ChatImageFilterPreset(
    label: 'Asli',
    previewMatrix: [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0],
  ),
  ChatImageFilterPreset(
    label: 'Cerah',
    previewMatrix: [
      1.06,
      0,
      0,
      0,
      10,
      0,
      1.06,
      0,
      0,
      10,
      0,
      0,
      1.06,
      0,
      10,
      0,
      0,
      0,
      1,
      0,
    ],
  ),
  ChatImageFilterPreset(
    label: 'Kontras',
    previewMatrix: [
      1.18,
      0,
      0,
      0,
      -23,
      0,
      1.18,
      0,
      0,
      -23,
      0,
      0,
      1.18,
      0,
      -23,
      0,
      0,
      0,
      1,
      0,
    ],
  ),
  ChatImageFilterPreset(
    label: 'Hangat',
    previewMatrix: [
      1.08,
      0,
      0,
      0,
      8,
      0,
      1.02,
      0,
      0,
      0,
      0,
      0,
      0.9,
      0,
      -4,
      0,
      0,
      0,
      1,
      0,
    ],
  ),
  ChatImageFilterPreset(
    label: 'Dingin',
    previewMatrix: [
      0.92,
      0,
      0,
      0,
      0,
      0,
      1.02,
      0,
      0,
      0,
      0,
      0,
      1.1,
      0,
      8,
      0,
      0,
      0,
      1,
      0,
    ],
  ),
  ChatImageFilterPreset(
    label: 'Abu-abu',
    previewMatrix: [
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ],
  ),
  ChatImageFilterPreset(
    label: 'Fokus',
    previewMatrix: [
      1.12,
      0,
      0,
      0,
      -14,
      0,
      1.12,
      0,
      0,
      -14,
      0,
      0,
      1.12,
      0,
      -14,
      0,
      0,
      0,
      1,
      0,
    ],
  ),
];

class ChatEditedImage {
  final Uint8List bytes;
  final String fileName;
  final String extension;
  final String caption;

  const ChatEditedImage({
    required this.bytes,
    required this.fileName,
    required this.extension,
    required this.caption,
  });
}

Uint8List _bakeChatImage(Map<String, Object?> args) {
  final source = args['bytes'] as Uint8List;
  final filterIndex = args['filterIndex'] as int;
  final maxDimension = args['maxDimension'] as int;
  final square = args['square'] as bool;

  var decoded = img.decodeImage(source);
  if (decoded == null) {
    throw const FormatException('Gambar tidak dapat dibaca.');
  }
  decoded = img.bakeOrientation(decoded);

  switch (filterIndex) {
    case 1:
      decoded = img.adjustColor(decoded, brightness: 1.06, saturation: 1.04);
      break;
    case 2:
      decoded = img.adjustColor(decoded, contrast: 1.18);
      break;
    case 3:
      decoded = img.adjustColor(decoded, saturation: 1.08, brightness: 1.02);
      decoded = img.colorOffset(decoded, red: 7, blue: -5);
      break;
    case 4:
      decoded = img.adjustColor(decoded, saturation: 0.95);
      decoded = img.colorOffset(decoded, red: -4, blue: 8);
      break;
    case 5:
      decoded = img.grayscale(decoded);
      break;
    case 6:
      decoded = img.adjustColor(decoded, contrast: 1.12, saturation: 0.98);
      break;
    default:
      break;
  }

  if (square) {
    decoded = img.copyResizeCropSquare(
      decoded,
      size: maxDimension,
      interpolation: img.Interpolation.average,
    );
    return Uint8List.fromList(img.encodePng(decoded, level: 6));
  }

  if (decoded.width > maxDimension || decoded.height > maxDimension) {
    if (decoded.width >= decoded.height) {
      decoded = img.copyResize(
        decoded,
        width: maxDimension,
        interpolation: img.Interpolation.average,
      );
    } else {
      decoded = img.copyResize(
        decoded,
        height: maxDimension,
        interpolation: img.Interpolation.average,
      );
    }
  }

  return Uint8List.fromList(img.encodeJpg(decoded, quality: 88));
}

class laman_editor_foto_chat extends StatefulWidget {
  final Uint8List sourceBytes;
  final String fileName;
  final bool stickerMode;

  const laman_editor_foto_chat({
    super.key,
    required this.sourceBytes,
    required this.fileName,
    this.stickerMode = false,
  });

  @override
  State<laman_editor_foto_chat> createState() => _laman_editor_foto_chatState();
}

class _laman_editor_foto_chatState extends State<laman_editor_foto_chat> {
  static const int _maxOutputDimension = 2048;
  static const int _stickerSize = 512;

  final TextEditingController _captionController = TextEditingController();
  late Uint8List _workingBytes;
  int _filterIndex = 0;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _workingBytes = widget.sourceBytes;
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF0F1523),
        content: Text(
          text,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
        ),
      ),
    );
  }

  Future<Uint8List> _processImage({required bool square}) async {
    return compute(_bakeChatImage, <String, Object?>{
      'bytes': _workingBytes,
      'filterIndex': _filterIndex,
      'maxDimension': square ? _stickerSize : _maxOutputDimension,
      'square': square,
    });
  }

  Future<void> _handleRotate() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      final rotated = await compute(_rotateChatImage, _workingBytes);
      if (!mounted) return;
      setState(() => _workingBytes = rotated);
    } catch (e) {
      _showMessage('Gagal memutar gambar.');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleCrop() async {
    if (_isProcessing || kIsWeb) return;
    setState(() => _isProcessing = true);
    File? tempFile;
    try {
      final tempDir = Directory.systemTemp;
      tempFile = File(
        '${tempDir.path}${Platform.pathSeparator}talkie_chat_src_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(_workingBytes, flush: true);
      final result = await editImageWithCropper(
        context: context,
        sourcePath: tempFile.path,
        maxWidth: _maxOutputDimension,
        maxHeight: _maxOutputDimension,
        compressFormat: ImageCompressFormat.jpg,
        outputExtension: 'jpg',
        compressQuality: 92,
        fileNamePrefix: 'talkie_chat',
      );
      if (result != null && mounted) {
        setState(() => _workingBytes = result.bytes);
      }
    } catch (e) {
      _showMessage('Gagal memotong gambar.');
    } finally {
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleSaveSticker() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      final bytes = await _processImage(square: true);
      await StickerStore.instance.addStickerBytes(bytes, extension: 'png');
      _showMessage('Stiker disimpan.');
    } catch (e) {
      _showMessage('Gagal menyimpan stiker.');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleSubmit() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      final square = widget.stickerMode;
      final bytes = await _processImage(square: square);
      if (!mounted) return;
      final now = DateTime.now();
      if (square) {
        Navigator.pop(
          context,
          ChatEditedImage(
            bytes: bytes,
            fileName: 'stiker_${now.millisecondsSinceEpoch}.png',
            extension: 'png',
            caption: '',
          ),
        );
      } else {
        Navigator.pop(
          context,
          ChatEditedImage(
            bytes: bytes,
            fileName: 'talkie_${now.millisecondsSinceEpoch}.jpg',
            extension: 'jpg',
            caption: _captionController.text.trim(),
          ),
        );
      }
    } catch (e) {
      _showMessage('Gagal memproses gambar.');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPreset = chatImageFilterPresets[_filterIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B101C),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.stickerMode ? 'Buat Stiker' : 'Edit & Filter',
          style: GoogleFonts.poppins(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Putar 90°',
            onPressed: _isProcessing ? null : _handleRotate,
            icon: const Icon(Icons.rotate_right_rounded),
          ),
          if (!kIsWeb)
            IconButton(
              tooltip: 'Potong',
              onPressed: _isProcessing ? null : _handleCrop,
              icon: const Icon(Icons.crop_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: ColorFiltered(
                    colorFilter: ColorFilter.matrix(
                      selectedPreset.previewMatrix,
                    ),
                    child: Image.memory(
                      _workingBytes,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                itemCount: chatImageFilterPresets.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final preset = chatImageFilterPresets[index];
                  final selected = index == _filterIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _filterIndex = index),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF38BDF8)
                                  : const Color(0xFF223048),
                              width: selected ? 2.2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ColorFiltered(
                            colorFilter: ColorFilter.matrix(
                              preset.previewMatrix,
                            ),
                            child: Image.memory(
                              _workingBytes,
                              fit: BoxFit.cover,
                              cacheWidth: 140,
                              gaplessPlayback: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          preset.label,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: selected
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFF94A3B8),
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (!widget.stickerMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: TextField(
                  controller: _captionController,
                  maxLines: 2,
                  minLines: 1,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Tambahkan keterangan...',
                    hintStyle: GoogleFonts.poppins(
                      color: const Color(0xFF64748B),
                      fontSize: 12.5,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF101725),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFF1D283C)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFF1D283C)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFF38BDF8)),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
              child: Row(
                children: [
                  if (!widget.stickerMode) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isProcessing ? null : _handleSaveSticker,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE2E8F0),
                          side: const BorderSide(color: Color(0xFF334155)),
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.emoji_emotions_outlined,
                          size: 19,
                        ),
                        label: Text(
                          'Jadikan Stiker',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: widget.stickerMode ? 1 : 1,
                    child: FilledButton.icon(
                      onPressed: _isProcessing ? null : _handleSubmit,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _isProcessing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              widget.stickerMode
                                  ? Icons.bookmark_add_rounded
                                  : Icons.send_rounded,
                              size: 18,
                            ),
                      label: Text(
                        widget.stickerMode ? 'Simpan Stiker' : 'Kirim',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Uint8List _rotateChatImage(Uint8List source) {
  var decoded = img.decodeImage(source);
  if (decoded == null) {
    throw const FormatException('Gambar tidak dapat dibaca.');
  }
  decoded = img.bakeOrientation(decoded);
  decoded = img.copyRotate(
    decoded,
    angle: 90,
    interpolation: img.Interpolation.average,
  );
  return Uint8List.fromList(img.encodeJpg(decoded, quality: 90));
}
