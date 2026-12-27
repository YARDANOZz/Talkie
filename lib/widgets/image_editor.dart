import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';

const int talkieMaxImageBytes = 5 * 1024 * 1024;

class EditedImage {
  final Uint8List bytes;
  final String extension;
  final String fileName;

  const EditedImage({
    required this.bytes,
    required this.extension,
    required this.fileName,
  });
}

Future<EditedImage?> editImageWithCropper({
  required BuildContext context,
  required String sourcePath,
  required int maxWidth,
  required int maxHeight,
  required ImageCompressFormat compressFormat,
  required String outputExtension,
  int compressQuality = 90,
  String fileNamePrefix = 'talkie_edit',
}) async {
  if (sourcePath.trim().isEmpty) {
    throw StateError('Sumber gambar tidak ditemukan.');
  }

  final uiSettings = <PlatformUiSettings>[
    AndroidUiSettings(
      toolbarTitle: 'Edit Gambar',
      toolbarColor: const Color(0xFF0B101C),
      toolbarWidgetColor: Colors.white,
      activeControlsWidgetColor: const Color(0xFF587DBD),
      backgroundColor: Colors.black,
      initAspectRatio: CropAspectRatioPreset.original,
      lockAspectRatio: false,
      freeStyleCropEnabled: true,
      hideBottomControls: false,
    ),
    IOSUiSettings(
      title: 'Edit Gambar',
      doneButtonTitle: 'Selesai',
      cancelButtonTitle: 'Batal',
      rotateButtonsHidden: false,
      rotateClockwiseButtonHidden: false,
      resetButtonHidden: false,
    ),
    if (kIsWeb)
      WebUiSettings(
        context: context,
        size: const CropperSize(width: 540, height: 420),
        viewMode: WebViewMode.mode_1,
        dragMode: WebDragMode.crop,
        movable: true,
        rotatable: true,
        scalable: true,
        zoomable: true,
        zoomOnTouch: true,
        zoomOnWheel: true,
        cropBoxMovable: true,
        cropBoxResizable: true,
        checkCrossOrigin: false,
        translations: const WebTranslations(
          title: 'Edit Gambar',
          rotateLeftTooltip: 'Putar kiri 90°',
          rotateRightTooltip: 'Putar kanan 90°',
          cancelButton: 'Batal',
          cropButton: 'Selesai',
        ),
        themeData: const WebThemeData(
          rotateIconColor: Colors.white,
          scaleSliderMinValue: 0.5,
          scaleSliderMaxValue: 3.0,
          scaleSliderDivisions: 25,
        ),
      ),
  ];

  final cropped = await ImageCropper().cropImage(
    sourcePath: sourcePath,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
    compressFormat: compressFormat,
    compressQuality: compressQuality,
    uiSettings: uiSettings,
  );
  if (cropped == null) return null;

  final bytes = await cropped.readAsBytes();
  if (bytes.isEmpty) {
    throw StateError('Hasil edit gambar kosong.');
  }

  final cleanExt = outputExtension
      .trim()
      .replaceAll('.', '')
      .toLowerCase();
  final extension = cleanExt.isEmpty ? 'jpg' : cleanExt;
  return EditedImage(
    bytes: bytes,
    extension: extension,
    fileName:
        '${fileNamePrefix}_${DateTime.now().millisecondsSinceEpoch}.$extension',
  );
}
