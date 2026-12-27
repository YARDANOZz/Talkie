// ignore_for_file: camel_case_types

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/widgets/image_editor.dart';
import 'package:talkie/widgets/menfess_video_player.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_buat_menfess extends StatefulWidget {
  const laman_buat_menfess({super.key});

  @override
  State<laman_buat_menfess> createState() => _laman_buat_menfessState();
}

class _laman_buat_menfessState extends State<laman_buat_menfess> {
  int _selectedBaseIndex = 0; // 0: Base Talkie (-Ikie!), 1: Lintas Kampus
  bool _isAnonymous = true;
  String _selectedCategory =
      'Curhat'; // Strictly: 'Curhat', 'Confess', 'Keluh Kesah'
  bool _allowComments = true;
  Uint8List? _selectedImageBytes;
  String? _selectedImageFileName;
  String? _selectedImageExtension;
  String? _selectedVideoPath;
  String? _selectedVideoExtension;
  bool _isSubmitting = false;

  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _targetController = TextEditingController();
  final TextEditingController _hashtagController = TextEditingController(
    text: '#Curhat',
  );

  final List<String> _suggestedTopics = [
    '#Curhat',
    '#Confess',
    '#KeluhKesah',
    '#Kampus',
    '#Random',
    '#Spotted',
    '#PerpusLantai2',
    '#TugasKuliah',
    '#DosenKiller',
  ];

  @override
  void initState() {
    super.initState();
    _contentController.addListener(() {
      setState(() {});
    });
    _hashtagController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _contentController.dispose();
    _targetController.dispose();
    _hashtagController.dispose();
    super.dispose();
  }

  void _showIdentityPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1523),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF334155),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pilih Identitas Pengirim',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.theater_comedy_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Kirim sbg Anonim',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Identitas dirahasiakan, profil asli tidak terlihat',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8),
                      fontSize: 12,
                    ),
                  ),
                  trailing: _isAnonymous
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF38BDF8),
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _isAnonymous = true;
                    });
                    Navigator.pop(ctx);
                  },
                ),
                const Divider(color: Color(0xFF1E293B)),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: UserAvatar(
                    memoryBytes: UserSession.instance.localAvatarBytes,
                    avatarUrl: UserSession.instance.avatarUrl,
                    initials: UserSession.instance.avatarInitials,
                    size: 40,
                    fontSize: 14,
                  ),
                  title: Text(
                    'Kirim publik (${UserSession.instance.handle})',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Tampilkan nama & foto profil asli kamu',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8),
                      fontSize: 12,
                    ),
                  ),
                  trailing: !_isAnonymous
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF38BDF8),
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _isAnonymous = false;
                    });
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage() async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      // Pada Web/Platform tertentu, image.path bisa berupa blob URL tanpa ekstensi,
      // sedangkan nama file asli tersimpan di image.name.
      String fileName = image.name.toLowerCase();
      String ext = '';
      if (fileName.contains('.')) {
        ext = fileName.split('.').last.toLowerCase();
      } else if (image.path.contains('.')) {
        ext = image.path.split('.').last.toLowerCase();
      }

      final mime = image.mimeType?.toLowerCase() ?? '';

      // Samakan dengan validasi backend: JPEG, PNG, atau WebP maksimal 5 MB.
      const allowedExtensions = ['png', 'jpg', 'jpeg', 'webp'];
      const allowedMimes = [
        'image/jpeg',
        'image/jpg',
        'image/png',
        'image/webp',
      ];
      final isAllowed =
          allowedExtensions.contains(ext) ||
          allowedMimes.contains(mime) ||
          (ext.isEmpty &&
              mime.isEmpty &&
              (image.name.isNotEmpty || image.path.isNotEmpty));

      if (!isAllowed) {
        _showFormatErrorDialog();
        return;
      }

      if (await image.length() > talkieMaxImageBytes) {
        _showErrorSnackBar('Ukuran gambar maksimal 5 MB.');
        return;
      }

      if (!mounted) return;
      final EditedImage? edited;
      try {
        edited = await editImageWithCropper(
          context: context,
          sourcePath: image.path,
          maxWidth: 2000,
          maxHeight: 2000,
          compressFormat: ImageCompressFormat.jpg,
          outputExtension: 'jpg',
          compressQuality: 88,
          fileNamePrefix: 'menfess',
        );
      } catch (e) {
        _showErrorSnackBar('Gagal mengedit gambar. Coba lagi.');
        return;
      }
      if (edited == null || !mounted) return;

      const editedAllowed = ['jpg', 'jpeg', 'png', 'webp'];
      if (!editedAllowed.contains(edited.extension)) {
        _showFormatErrorDialog();
        return;
      }
      if (edited.bytes.isEmpty) {
        _showErrorSnackBar('Hasil edit gambar kosong. Coba lagi.');
        return;
      }
      if (edited.bytes.length > talkieMaxImageBytes) {
        _showErrorSnackBar(
          'Ukuran gambar hasil edit melebihi 5 MB. Coba crop lebih kecil.',
        );
        return;
      }

      setState(() {
        _selectedImageBytes = edited!.bytes;
        _selectedImageFileName = edited.fileName;
        _selectedImageExtension = edited.extension.toUpperCase();
        _selectedVideoPath = null;
        _selectedVideoExtension = null;
      });
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Gagal membuka galeri.');
    }
  }

  Future<void> _pickVideo() async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final XFile? video = await picker.pickVideo(source: ImageSource.gallery);

      if (video != null) {
        final fileName = video.name.toLowerCase();
        String ext = '';
        if (fileName.contains('.')) {
          ext = fileName.split('.').last.toLowerCase();
        } else if (video.path.contains('.')) {
          ext = video.path.split('.').last.toLowerCase();
        }

        final mime = video.mimeType?.toLowerCase() ?? '';
        const allowedExtensions = ['mp4', 'mov', 'webm', 'mkv', 'avi', 'm4v'];
        final isAllowed =
            allowedExtensions.contains(ext) ||
            mime.startsWith('video/') ||
            (ext.isEmpty && (video.name.isNotEmpty || video.path.isNotEmpty));

        if (!isAllowed) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Format video tidak didukung. Gunakan .MP4, .MOV, atau .WEBM.',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
          return;
        }

        final displayExt = ext.isNotEmpty ? ext.toUpperCase() : 'MP4';

        setState(() {
          _selectedVideoPath = video.path;
          _selectedVideoExtension = displayExt;
          _selectedImageBytes = null;
          _selectedImageFileName = null;
          _selectedImageExtension = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal memilih video: $e',
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  void _showFormatErrorDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F1523),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
        ),
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Color(0xFFEF4444),
          size: 40,
        ),
        title: Text(
          'Format File Tidak Didukung',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Hanya file gambar .PNG, .JPG, atau .WEBP maksimal 5 MB yang diperbolehkan.',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: const Color(0xFF94A3B8),
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            ),
            child: Text(
              'Mengerti',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _submitMenfess() async {
    if (_isSubmitting) return;

    final text = _contentController.text.trim();
    final imageBytes = _selectedImageBytes;
    if (text.isEmpty && imageBytes == null && _selectedVideoPath == null) {
      _showErrorSnackBar('Tulis uneg-uneg atau ceritamu terlebih dahulu ya!');
      return;
    }

    final baseType = _selectedBaseIndex == 0
        ? 'Base Talkie (-Ikie!)'
        : 'Lintas Kampus';

    String finalTag = _hashtagController.text.trim();
    if (finalTag.isEmpty) {
      finalTag = '#${_selectedCategory.replaceAll(' ', '')}';
    } else if (!finalTag.startsWith('#')) {
      finalTag = '#$finalTag';
    }

    setState(() {
      _isSubmitting = true;
    });

    String? uploadedImageUrl;
    if (imageBytes != null) {
      try {
        final uploadResult = await DatabaseApiService.instance
            .uploadMenfessImage(
              imageBytes: imageBytes,
              fileName: _selectedImageFileName,
            );
        if (!mounted) return;
        if (!uploadResult.isSuccess) {
          setState(() {
            _isSubmitting = false;
          });
          _showErrorSnackBar(
            uploadResult.errorMessage ?? 'Gagal mengunggah gambar.',
          );
          return;
        }
        uploadedImageUrl = uploadResult.imageUrl;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
        });
        _showErrorSnackBar(
          'Gagal mengunggah gambar. Periksa koneksi lalu coba lagi.',
        );
        return;
      }
    }

    String? uploadedVideoUrl;
    if (_selectedVideoPath != null) {
      try {
        final uploadResult = await DatabaseApiService.instance
            .uploadMenfessVideo(videoPath: _selectedVideoPath!);
        if (!mounted) return;
        if (!uploadResult.isSuccess) {
          setState(() {
            _isSubmitting = false;
          });
          _showErrorSnackBar(
            uploadResult.errorMessage ?? 'Gagal mengunggah video.',
          );
          return;
        }
        uploadedVideoUrl = uploadResult.videoUrl;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
        });
        _showErrorSnackBar(
          'Gagal mengunggah video. Periksa koneksi lalu coba lagi.',
        );
        return;
      }
    }

    if (!mounted) return;

    // Publish to server first; only show success after server confirms.
    final publishResult = await MenfessStore.instance.addPost(
      content: text,
      target: _targetController.text.trim(),
      tag: finalTag,
      category: _selectedCategory,
      imagePath: uploadedImageUrl,
      videoPath: uploadedVideoUrl,
      baseType: baseType,
      isAnonymous: _isAnonymous,
      allowComments: _allowComments,
    );
    if (!mounted) return;
    if (!publishResult.success) {
      setState(() {
        _isSubmitting = false;
      });
      _showErrorSnackBar(
        publishResult.errorMessage ??
            'Gagal mempublikasikan menfess. Periksa koneksi lalu coba lagi.',
      );
      return;
    }

    // Pop back down
    Navigator.of(context).pop(true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF10B981),
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Menfess berhasil dikirim dan terbit! 🎉',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF1E293B)),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: SafeArea(
        child: Column(
          children: [
            // ===== Top Bar (Back Button + Title) =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF131A28),
                          border: Border.all(
                            color: const Color(0xFF222E42),
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.chevron_left_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    'Buat Menfess',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // ===== Scrollable Form Content =====
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== Segmented Tab (Base Talkie vs Lintas Kampus) =====
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF101726),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFF1D283C),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedBaseIndex = 0;
                                });
                              },
                              behavior: HitTestBehavior.opaque,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: _selectedBaseIndex == 0
                                      ? const Color(0xFF3B82F6)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Base Talkie (-Ikie!)',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: _selectedBaseIndex == 0
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: _selectedBaseIndex == 0
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedBaseIndex = 1;
                                });
                              },
                              behavior: HitTestBehavior.opaque,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: _selectedBaseIndex == 1
                                      ? const Color(0xFF3B82F6)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Lintas Kampus',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: _selectedBaseIndex == 1
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: _selectedBaseIndex == 1
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ===== Identity Pill (Kirim sbg Anonim v) =====
                    GestureDetector(
                      onTap: _showIdentityPicker,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF131A28),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF222E42),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isAnonymous
                                  ? 'Kirim sbg Anonim'
                                  : 'Kirim publik (${UserSession.instance.handle})',
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ===== Main Text Input Card =====
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F1523),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF1D283C),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _contentController,
                            maxLines: 7,
                            maxLength: 300,
                            buildCounter: (
                              context, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null, // Hide default counter
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: const Color(0xFFE2E8F0),
                              height: 1.45,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              hintText:
                                  'Tulis uneg-uneg atau ceritamu di sini...',
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 13.5,
                                color: const Color(0xFF64748B),
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Action Icons (Image, Chart/Poll, Smile)
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: _pickImage,
                                    behavior: HitTestBehavior.opaque,
                                    child: Icon(
                                      _selectedImageBytes != null
                                          ? Icons.image_rounded
                                          : Icons.image_outlined,
                                      size: 22,
                                      color: _selectedImageBytes != null
                                          ? const Color(0xFF38BDF8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  GestureDetector(
                                    onTap: _pickVideo,
                                    behavior: HitTestBehavior.opaque,
                                    child: Icon(
                                      _selectedVideoPath != null
                                          ? Icons.videocam_rounded
                                          : Icons.videocam_outlined,
                                      size: 23,
                                      color: _selectedVideoPath != null
                                          ? const Color(0xFF38BDF8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  GestureDetector(
                                    onTap: () {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Fitur polling segera hadir',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                            ),
                                          ),
                                          duration: const Duration(seconds: 1),
                                        ),
                                      );
                                    },
                                    child: const Icon(
                                      Icons.bar_chart_rounded,
                                      size: 22,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  GestureDetector(
                                    onTap: () {
                                      // Insert quick emoji into text
                                      _contentController.text =
                                          '${_contentController.text} 😊';
                                    },
                                    child: const Icon(
                                      Icons.sentiment_satisfied_outlined,
                                      size: 22,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),

                              // Character Counter
                              Text(
                                '${_contentController.text.length}/300',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),

                          // Image Attachment Preview
                          if (_selectedImageBytes != null) ...[
                            const SizedBox(height: 14),
                            Stack(
                              children: [
                                Container(
                                  width: double.infinity,
                                  height: 180,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFF2563EB)
                                          .withValues(alpha: 0.5),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(13),
                                    child: Image.memory(
                                      _selectedImageBytes!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: 180,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                                color: const Color(0xFF1E293B),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  'Gagal memuat preview gambar',
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 12,
                                                    color: const Color(
                                                      0xFF94A3B8,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.7,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFF38BDF8)
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.image_rounded,
                                          size: 13,
                                          color: Color(0xFF38BDF8),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '.${_selectedImageExtension ?? 'JPG'}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: GestureDetector(
                                    onTap: _isSubmitting
                                        ? null
                                        : () {
                                            setState(() {
                                              _selectedImageBytes = null;
                                              _selectedImageFileName = null;
                                              _selectedImageExtension = null;
                                            });
                                          },
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.75,
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFEF4444)
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: Color(0xFFEF4444),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (_selectedVideoPath != null) ...[
                            const SizedBox(height: 12),
                            Stack(
                              children: [
                                MenfessVideoPlayer(
                                  videoPath: _selectedVideoPath!,
                                  maxHeight: 240,
                                ),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.7,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFF38BDF8)
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.videocam_rounded,
                                          size: 13,
                                          color: Color(0xFF38BDF8),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '.${_selectedVideoExtension ?? 'MP4'}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedVideoPath = null;
                                        _selectedVideoExtension = null;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.75,
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFEF4444)
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: Color(0xFFEF4444),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ===== Target Input (Untuk: @crush, fakultas, atau umum...) =====
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F1523),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF1D283C),
                          width: 1.2,
                        ),
                      ),
                      child: TextField(
                        controller: _targetController,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: const Color(0xFFE2E8F0),
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          hintText: 'Untuk : @crush, fakultas, atau umum...',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF64748B),
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ===== Section: Topik & Kolom Tagar Bebas =====
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pilih / Buat Tagar',
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Bebas kustomisasi',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: const Color(0xFF38BDF8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Kolom Tagar Input Bebas
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F1523),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF1D283C),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '#',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF38BDF8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _hashtagController,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFFE2E8F0),
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                hintText: 'Ketik tagar bebas (contoh: #Curhat, #Kampus)...',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  color: const Color(0xFF64748B),
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          if (_hashtagController.text.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _hashtagController.clear();
                                });
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Saran Tagar di bawahnya
                    Text(
                      'Saran Tagar Populer:',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _suggestedTopics.map((topic) {
                        final isSelected =
                            _hashtagController.text.trim().toLowerCase() ==
                            topic.toLowerCase();
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _hashtagController.text = topic;
                            });
                          },
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF131A28),
                              borderRadius: BorderRadius.circular(20),
                              border: isSelected
                                  ? null
                                  : Border.all(
                                      color: const Color(0xFF222E42),
                                      width: 1,
                                    ),
                            ),
                            child: Text(
                              topic,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),

                    // ===== Section: Kategori (Hanya 3 Pilihan) =====
                    Row(
                      children: [
                        Text(
                          'Kategori Menfess',
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB)
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Wajib Pilih',
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF38BDF8),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    const SizedBox(height: 12),

                    // 3 Pilihan: Curhat, Confess, Keluh Kesah
                    Row(
                      children: [
                        _buildCategoryCard(
                          category: 'Curhat',
                          icon: Icons.chat_bubble_outline_rounded,
                          color: const Color(0xFF38BDF8),
                          desc: 'Curahan hati',
                        ),
                        const SizedBox(width: 10),
                        _buildCategoryCard(
                          category: 'Confess',
                          icon: Icons.favorite_border_rounded,
                          color: const Color(0xFFF43F5E),
                          desc: 'Ungkapan cinta',
                        ),
                        const SizedBox(width: 10),
                        _buildCategoryCard(
                          category: 'Keluh Kesah',
                          icon: Icons.sentiment_dissatisfied_rounded,
                          color: const Color(0xFFF59E0B),
                          desc: 'Lelah / komplain',
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // ===== Switch: Izinkan Komentar & Balasan =====
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F1523),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF1D283C),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Izinkan Komentar & Balasan',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                          Switch(
                            value: _allowComments,
                            activeThumbColor: Colors.white,
                            activeTrackColor: const Color(0xFF3B82F6),
                            inactiveTrackColor: const Color(0xFF1E293B),
                            inactiveThumbColor: const Color(0xFF64748B),
                            onChanged: (val) {
                              setState(() {
                                _allowComments = val;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ===== Button: Kirim Menfess =====
                    GestureDetector(
                      onTap: _isSubmitting ? null : _submitMenfess,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          color: _isSubmitting
                              ? const Color(0xFF334155)
                              : const Color(0xFF5BA2F4),
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: _isSubmitting
                              ? null
                              : [
                                  BoxShadow(
                                    color: const Color(0xFF3B82F6)
                                        .withValues(alpha: 0.35),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        alignment: Alignment.center,
                        child: _isSubmitting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    _selectedImageBytes != null
                                        ? 'Mengunggah gambar...'
                                        : 'Mengirim menfess...',
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                'Kirim Menfess',
                                style: GoogleFonts.poppins(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.3,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // Category Card Builder (Curhat, Confess, Keluh Kesah)
  // ==========================================
  Widget _buildCategoryCard({
    required String category,
    required IconData icon,
    required Color color,
    required String desc,
  }) {
    final isSelected = _selectedCategory == category;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedCategory = category;
            if (_hashtagController.text.trim().isEmpty ||
                _suggestedTopics.contains(_hashtagController.text.trim())) {
              _hashtagController.text = '#${category.replaceAll(' ', '')}';
            }
          });
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF162238)
                : const Color(0xFF0F1523),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF38BDF8)
                  : const Color(0xFF1D283C),
              width: isSelected ? 1.8 : 1.2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? color.withValues(alpha: 0.2)
                      : const Color(0xFF131A28),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 19,
                  color: isSelected ? color : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                category,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: isSelected
                      ? const Color(0xFF93C5FD)
                      : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? const Color(0xFF38BDF8)
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF38BDF8)
                        : const Color(0xFF334155),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        size: 11,
                        color: Color(0xFF080C14),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
