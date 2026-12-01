// ignore_for_file: camel_case_types

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/services/chat_store.dart';

class laman_isi_pesan extends StatefulWidget {
  final String? chatId;
  final String name;
  final String tag;
  final String status;
  final String avatarText;

  const laman_isi_pesan({
    super.key,
    this.chatId,
    this.name = 'Anonim #284',
    this.tag = 'Teknik',
    this.status = 'Aktif 5 menit lalu • Enkripsi Anonim',
    this.avatarText = 'TS',
  });

  @override
  State<laman_isi_pesan> createState() => _laman_isi_pesanState();
}

class _laman_isi_pesanState extends State<laman_isi_pesan> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late String _activeChatId;

  @override
  void initState() {
    super.initState();
    if (widget.chatId != null && widget.chatId!.isNotEmpty) {
      _activeChatId = widget.chatId!;
    } else {
      // Cari chat berdasarkan nama atau ambil chat pertama
      final existingChat = ChatStore.instance.chats.firstWhere(
        (c) => c.name == widget.name,
        orElse: () => ChatStore.instance.chats.isNotEmpty
            ? ChatStore.instance.chats.first
            : ChatStore.instance.createChat(
                name: widget.name,
                tag: widget.tag,
                initialMessage: 'Halo! Salam kenal.',
              ),
      );
      _activeChatId = existingChat.id;
    }

    // Tandai pesan sudah dibaca
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ChatStore.instance.markAsRead(_activeChatId);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    ChatStore.instance.sendMessage(_activeChatId, text);
    _messageController.clear();
    _scrollToBottom();
  }

  // ===== 1. KAMERA =====
  Future<File?> _getLatestCameraRollPhoto() async {
    if (kIsWeb) return null;
    try {
      final userProfile = Platform.environment['USERPROFILE'];
      if (userProfile == null) return null;
      final cameraRollDir = Directory('$userProfile\\Pictures\\Camera Roll');
      if (await cameraRollDir.exists()) {
        final files = cameraRollDir.listSync().whereType<File>().where((f) {
          final lower = f.path.toLowerCase();
          return lower.endsWith('.jpg') ||
              lower.endsWith('.jpeg') ||
              lower.endsWith('.png');
        }).toList();
        if (files.isNotEmpty) {
          files.sort(
            (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
          );
          final latest = files.first;
          // Ambil jika foto dibuat dalam 10 menit terakhir
          if (DateTime.now().difference(latest.lastModifiedSync()).inMinutes <
              10) {
            return latest;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _handleCamera() async {
    if (!kIsWeb && Platform.isWindows) {
      // 1. Buka aplikasi Kamera Windows milik user
      try {
        await Process.run('cmd', ['/c', 'start', 'microsoft.windows.camera:']);
      } catch (e) {
        debugPrint('Gagal membuka Kamera Windows: $e');
      }

      if (!mounted) return;

      // 2. Tampilkan dialog kontrol kamera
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
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF43F5E)
                              .withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          color: Color(0xFFF43F5E),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kamera Windows Terbuka',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Ambil foto di jendela Kamera Windows Anda',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Setelah mengambil foto di aplikasi kamera, pilih opsi di bawah untuk mengirimkannya ke obrolan:',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      color: const Color(0xFFCBD5E1),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Tombol 1: Kirim Foto Terbaru dari Kamera Roll
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF43F5E),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.flash_on_rounded, size: 20),
                      label: Text(
                        'Kirim Foto Terbaru dari Kamera',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final latestPhoto = await _getLatestCameraRollPhoto();
                        if (latestPhoto != null) {
                          ChatStore.instance.sendMessage(
                            _activeChatId,
                            '',
                            type: MessageType.image,
                            mediaPath: latestPhoto.path,
                          );
                          _scrollToBottom();
                        } else {
                          // Jika belum terdeteksi otomatis, buka explorer untuk memilih
                          const XTypeGroup typeGroup = XTypeGroup(
                            label: 'Gambar / Foto',
                            extensions: <String>[
                              'jpg',
                              'jpeg',
                              'png',
                              'webp',
                              'bmp',
                            ],
                          );
                          final XFile? file = await openFile(
                            acceptedTypeGroups: [typeGroup],
                          );
                          if (file != null) {
                            ChatStore.instance.sendMessage(
                              _activeChatId,
                              '',
                              type: MessageType.image,
                              mediaPath: file.path,
                            );
                            _scrollToBottom();
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Tombol 2: Pilih Manual dari File Explorer
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF334155)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(
                        Icons.folder_open_rounded,
                        size: 18,
                        color: Color(0xFF94A3B8),
                      ),
                      label: Text(
                        'Pilih Foto dari File Explorer',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500,
                          fontSize: 12.5,
                          color: const Color(0xFFE2E8F0),
                        ),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        const XTypeGroup typeGroup = XTypeGroup(
                          label: 'Gambar / Foto',
                          extensions: <String>[
                            'jpg',
                            'jpeg',
                            'png',
                            'webp',
                            'bmp',
                          ],
                        );
                        final XFile? file = await openFile(
                          acceptedTypeGroups: [typeGroup],
                        );
                        if (file != null) {
                          ChatStore.instance.sendMessage(
                            _activeChatId,
                            '',
                            type: MessageType.image,
                            mediaPath: file.path,
                          );
                          _scrollToBottom();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          );
        },
      );
    } else {
      // Android / iOS / perangkat fisik: Buka kamera hardware langsung
      try {
        final picker = ImagePicker();
        final XFile? photo = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
        );

        if (photo != null) {
          ChatStore.instance.sendMessage(
            _activeChatId,
            '',
            type: MessageType.image,
            mediaPath: photo.path,
          );
          _scrollToBottom();
        }
      } catch (e) {
        debugPrint('Error kamera perangkat: $e');
      }
    }
  }

  // ===== 2. FILE / DOKUMEN =====
  Future<void> _handleFilePicker() async {
    const XTypeGroup typeGroup = XTypeGroup(
      label: 'Semua File',
      extensions: <String>[
        'pdf',
        'doc',
        'docx',
        'xls',
        'xlsx',
        'ppt',
        'pptx',
        'txt',
        'zip',
        'rar',
        '7z',
        'jpg',
        'jpeg',
        'png',
        'mp4',
        'mp3',
      ],
    );
    final XFile? file = await openFile(acceptedTypeGroups: [typeGroup]);
    if (file != null) {
      int fileBytes = 0;
      try {
        fileBytes = await file.length();
      } catch (_) {}
      final sizeStr = fileBytes > 1024 * 1024
          ? '${(fileBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
          : '${(fileBytes / 1024).toStringAsFixed(0)} KB';
      ChatStore.instance.sendMessage(
        _activeChatId,
        file.name,
        type: MessageType.file,
        fileName: file.name,
        fileSize: sizeStr,
        mediaPath: file.path,
      );
      _scrollToBottom();
    }
  }

  // ===== POPUP ATTACHMENT MENU (WHATSAPP STYLE) =====
  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 75),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: const Color(0xFF0F1523),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF1E293B), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF334155),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // 1. Kamera
                  _buildAttachmentOption(
                    icon: Icons.camera_alt_rounded,
                    label: 'Kamera',
                    colors: [const Color(0xFFF43F5E), const Color(0xFFE11D48)],
                    onTap: () {
                      Navigator.pop(ctx);
                      _handleCamera();
                    },
                  ),
                  // 2. File
                  _buildAttachmentOption(
                    icon: Icons.insert_drive_file_rounded,
                    label: 'File',
                    colors: [const Color(0xFF8B5CF6), const Color(0xFF6D28D9)],
                    onTap: () {
                      Navigator.pop(ctx);
                      _handleFilePicker();
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors[0].withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: const Color(0xFFE2E8F0),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ===== BUBBLE MEDIA WIDGETS =====
  Widget _buildFileBubble(ChatMessage msg, bool isMe) {
    final fileName =
        msg.fileName ?? (msg.text.isNotEmpty ? msg.text : 'Dokumen');
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toUpperCase()
        : 'DOC';

    Color extColor = const Color(0xFF8B5CF6);
    if (ext == 'PDF') {
      extColor = const Color(0xFFEF4444);
    } else if (ext == 'DOC' || ext == 'DOCX') {
      extColor = const Color(0xFF2563EB);
    } else if (ext == 'ZIP' || ext == 'RAR') {
      extColor = const Color(0xFF10B981);
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF1D4ED8) : const Color(0xFF0B101D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMe ? const Color(0xFF3B82F6) : const Color(0xFF1E293B),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: extColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: extColor, width: 1),
            ),
            alignment: Alignment.center,
            child: Text(
              ext,
              style: GoogleFonts.poppins(
                color: extColor,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${msg.fileSize ?? "1.5 MB"} • $ext',
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: isMe
                        ? Colors.white.withValues(alpha: 0.7)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFF2563EB) : const Color(0xFF162032),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.arrow_downward_rounded,
              size: 15,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageBubble(ChatMessage msg, bool isMe) {
    final mediaPath = msg.mediaPath;

    Widget imageWidget;
    if (mediaPath != null && mediaPath.startsWith('assets/')) {
      imageWidget = Image.asset(
        mediaPath,
        width: double.infinity,
        height: 180,
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, stack) => _buildImagePlaceholder(),
      );
    } else if (mediaPath != null &&
        (mediaPath.startsWith('blob:') || mediaPath.startsWith('http'))) {
      imageWidget = Image.network(
        mediaPath,
        width: double.infinity,
        height: 180,
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, stack) => _buildImagePlaceholder(),
      );
    } else if (mediaPath != null && !kIsWeb && File(mediaPath).existsSync()) {
      imageWidget = Image.file(
        File(mediaPath),
        width: double.infinity,
        height: 180,
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, stack) => _buildImagePlaceholder(),
      );
    } else {
      imageWidget = _buildImagePlaceholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          imageWidget,
          if (msg.text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              msg.text,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: isMe ? Colors.white : const Color(0xFFE2E8F0),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 160,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.camera_alt_rounded,
            size: 38,
            color: Color(0xFF38BDF8),
          ),
          const SizedBox(height: 6),
          Text(
            'Foto Kamera',
            style: GoogleFonts.poppins(
              color: const Color(0xFF94A3B8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ChatStore.instance,
      builder: (context, _) {
        final currentChat = ChatStore.instance.getChatById(_activeChatId);
        final messages = currentChat?.messages ?? [];

        return Scaffold(
          backgroundColor: const Color(0xFF080C14),
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(70),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0B101C),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF161F2E), width: 1),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      // Back button
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),

                      const SizedBox(width: 4),

                      // Avatar
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF1E3A8A),
                              border: Border.all(
                                color: const Color(0xFF2563EB),
                                width: 1.5,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              widget.avatarText,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          // Small megaphone badge
                          Positioned(
                            bottom: -2,
                            right: -2,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: const BoxDecoration(
                                color: Color(0xFF2563EB),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.campaign_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(width: 12),

                      // Name, Tag & Status
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  widget.name,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Tag
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF162032),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFF223048),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    widget.tag,
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF38BDF8),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF10B981),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    widget.status,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF64748B),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              // Chat Messages List
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  children: [
                    // Timestamp Center Pill: "Hari ini, 14:15"
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101725),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Hari Ini, 14:15',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),

                    // Encryption & Anonymous Notice Box
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F1523),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFF1C273B),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: Color(0xFF38BDF8),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: const Color(0xFF94A3B8),
                                  height: 1.4,
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Obrolan ini sepenuhnya anonim & terenkripsi end-to-end. Identitas aslimu disamarkan sebagai ',
                                  ),
                                  TextSpan(
                                    text: '#Kamu',
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF38BDF8),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const TextSpan(text: '.'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Message Bubbles
                    if (messages.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: Text(
                            'Belum ada pesan dalam obrolan ini.\nKirim pesan pertama kamu sekarang!',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ...List.generate(messages.length, (index) {
                      final msg = messages[index];
                      final isMe = msg.isMe;
                      final time = msg.time;

                      Widget contentWidget;
                      if (msg.type == MessageType.image) {
                        contentWidget = _buildImageBubble(msg, isMe);
                      } else if (msg.type == MessageType.file) {
                        contentWidget = _buildFileBubble(msg, isMe);
                      } else {
                        contentWidget = Text(
                          msg.text,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: isMe
                                ? Colors.white
                                : const Color(0xFFE2E8F0),
                            height: 1.42,
                          ),
                        );
                      }

                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: msg.type == MessageType.image ? 6 : 14,
                            vertical: msg.type == MessageType.image ? 6 : 10,
                          ),
                          decoration: BoxDecoration(
                            color: isMe
                                ? const Color(0xFF2563EB)
                                : const Color(0xFF101725),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(isMe ? 18 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 18),
                            ),
                            border: isMe
                                ? null
                                : Border.all(
                                    color: const Color(0xFF1D283C),
                                    width: 1,
                                  ),
                          ),
                          child: Column(
                            crossAxisAlignment: isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              contentWidget,
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    time,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: isMe
                                          ? Colors.white.withValues(alpha: 0.7)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  if (isMe) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.done_all_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Bottom Input Bar
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
                decoration: const BoxDecoration(
                  color: Color(0xFF070B13),
                  border: Border(
                    top: BorderSide(color: Color(0xFF161F2E), width: 1),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      // (+) Attachment Button (WhatsApp Style: Kamera, Musik, File)
                      GestureDetector(
                        onTap: _showAttachmentMenu,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFF131A28),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.add,
                            size: 20,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Text Input
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF101725),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: const Color(0xFF1D283C),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _messageController,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                  cursorColor: const Color(0xFF38BDF8),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText: 'Ketik pesan anonim...',
                                    hintStyle: GoogleFonts.poppins(
                                      color: const Color(0xFF64748B),
                                      fontSize: 12.5,
                                    ),
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                  onSubmitted: (_) => _sendMessage(),
                                ),
                              ),
                              // Smile Emoji Icon
                              GestureDetector(
                                onTap: () {},
                                behavior: HitTestBehavior.opaque,
                                child: const Icon(
                                  Icons.sentiment_satisfied_alt_outlined,
                                  size: 20,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Image / Camera Icon
                              GestureDetector(
                                onTap: _handleCamera,
                                behavior: HitTestBehavior.opaque,
                                child: const Icon(
                                  Icons.image_outlined,
                                  size: 20,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Send Button
                      GestureDetector(
                        onTap: _sendMessage,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2563EB),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.send_rounded,
                            size: 19,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
