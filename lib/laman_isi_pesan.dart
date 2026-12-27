// ignore_for_file: camel_case_types

import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talkie/laman_profil_user.dart';
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/services/chat_store.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_isi_pesan extends StatefulWidget {
  final String? chatId;
  final String? peerEmail;
  final String name;
  final String tag;
  final String status;
  final String avatarText;
  final String? avatarUrl;

  const laman_isi_pesan({
    super.key,
    this.chatId,
    this.peerEmail,
    this.name = 'Obrolan Baru',
    this.tag = 'Curhat',
    this.status = 'Aktif • Enkripsi Anonim',
    this.avatarText = 'TK',
    this.avatarUrl,
  });

  @override
  State<laman_isi_pesan> createState() => _laman_isi_pesanState();
}

class _laman_isi_pesanState extends State<laman_isi_pesan> {
  static const double _bottomFollowThreshold = 120;
  static const Duration _autoScrollDuration = Duration(milliseconds: 240);

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late String _activeChatId;
  Timer? _roomPollTimer;

  bool _hasLoadedInitialHistory = false;
  bool _hasPositionedInitialScroll = false;
  bool _isScrollFrameScheduled = false;
  bool _pendingInitialJump = false;
  bool _pendingFollowScroll = false;
  bool _isAutoScrolling = false;
  bool _followAfterAutoScroll = false;
  bool _isSendingMessage = false;
  String? _latestMessageId;

  @override
  void initState() {
    super.initState();
    if (widget.chatId != null && widget.chatId!.isNotEmpty) {
      _activeChatId = widget.chatId!;
    } else {
      final matching = ChatStore.instance.chats.where(
        (c) => c.name == widget.name,
      );
      _activeChatId = matching.isNotEmpty ? matching.first.id : '';
    }

    ChatStore.instance.addListener(_handleChatStoreChanged);

    // Tandai pesan sudah dibaca & mulai sinkronisasi live pesan antar user
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadInitialHistory());
    });

    if (_activeChatId.isNotEmpty) {
      _roomPollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        unawaited(ChatStore.instance.fetchChatRoom(_activeChatId));
      });
    }
  }

  @override
  void dispose() {
    _roomPollTimer?.cancel();
    ChatStore.instance.removeListener(_handleChatStoreChanged);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialHistory() async {
    if (_activeChatId.isEmpty) {
      _hasLoadedInitialHistory = true;
      _hasPositionedInitialScroll = true;
      return;
    }

    await ChatStore.instance.fetchChatRoom(_activeChatId);
    if (!mounted) return;
    await ChatStore.instance.markAsRead(_activeChatId);
    if (!mounted) return;

    final chat = ChatStore.instance.getChatById(_activeChatId);
    final messages = chat?.messages ?? const <ChatMessage>[];
    _latestMessageId = messages.isEmpty ? null : messages.last.id;
    _hasLoadedInitialHistory = true;
    if (messages.isEmpty) {
      _hasPositionedInitialScroll = true;
      return;
    }
    _scheduleScroll(initialJump: true);
  }

  void _handleChatStoreChanged() {
    if (!mounted) return;
    final chat = ChatStore.instance.getChatById(_activeChatId);
    if (chat == null) return;
    _handleMessagesForScroll(chat.messages);
  }

  void _handleMessagesForScroll(List<ChatMessage> messages) {
    final newestId = messages.isEmpty ? null : messages.last.id;
    if (!_hasLoadedInitialHistory) {
      _latestMessageId = newestId;
      return;
    }
    if (!_hasPositionedInitialScroll) {
      _latestMessageId = newestId;
      if (messages.isNotEmpty) {
        _scheduleScroll(initialJump: true);
      } else {
        _hasPositionedInitialScroll = true;
      }
      return;
    }

    final hasNewMessage = newestId != null && newestId != _latestMessageId;
    _latestMessageId = newestId;
    if (hasNewMessage && (_isNearBottom() || _isAutoScrolling)) {
      _scheduleScroll(followLatest: true);
    }
  }

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return false;
    final position = _scrollController.position;
    if (!position.hasContentDimensions ||
        !position.hasViewportDimension ||
        !position.hasPixels) {
      return false;
    }
    return position.maxScrollExtent - position.pixels <= _bottomFollowThreshold;
  }

  void _scheduleScroll({bool initialJump = false, bool followLatest = false}) {
    if (!mounted) return;
    if (initialJump) _pendingInitialJump = true;
    if (followLatest) _pendingFollowScroll = true;
    if (_isScrollFrameScheduled) return;

    _isScrollFrameScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isScrollFrameScheduled = false;
      final runInitialJump = _pendingInitialJump;
      final runFollowScroll = _pendingFollowScroll;
      _pendingInitialJump = false;
      _pendingFollowScroll = false;

      if (!mounted || !_scrollController.hasClients) return;
      if (runInitialJump) {
        _jumpToLatest();
      } else if (runFollowScroll) {
        unawaited(_animateToLatest());
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _jumpToLatest() {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (!position.hasContentDimensions) return;
    _scrollController.jumpTo(position.maxScrollExtent);
    _hasPositionedInitialScroll = true;
  }

  Future<void> _animateToLatest() async {
    if (_isAutoScrolling) {
      _followAfterAutoScroll = true;
      return;
    }
    _isAutoScrolling = true;
    try {
      do {
        _followAfterAutoScroll = false;
        if (!mounted || !_scrollController.hasClients) break;
        final position = _scrollController.position;
        if (!position.hasContentDimensions) break;
        await _scrollController.animateTo(
          position.maxScrollExtent,
          duration: _autoScrollDuration,
          curve: Curves.easeOut,
        );
      } while (_followAfterAutoScroll &&
          mounted &&
          _scrollController.hasClients);
    } catch (e) {
      debugPrint('Talkie chat auto-scroll skipped: $e');
    } finally {
      _isAutoScrolling = false;
    }
  }

  void _scrollToBottom() {
    _scheduleScroll(followLatest: true);
  }

  void _showChatError(String? message) {
    if (!mounted) return;
    final text = message?.trim() ?? '';
    if (text.contains('masih diproses') || text.contains('masih dikirim')) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFEF4444),
        content: Text(
          text.isNotEmpty
              ? text
              : 'Gagal mengirim pesan. Periksa koneksi lalu coba lagi.',
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
        ),
      ),
    );
  }

  Future<bool> _sendChatMessage(
    String text, {
    MessageType type = MessageType.text,
    String? mediaPath,
    String? fileName,
    String? fileSize,
    String? duration,
  }) async {
    if (_activeChatId.isEmpty) {
      _showChatError('Obrolan belum siap.');
      return false;
    }
    if (_isSendingMessage) return false;
    _isSendingMessage = true;
    try {
      final result = await ChatStore.instance.sendMessage(
        _activeChatId,
        text,
        type: type,
        mediaPath: mediaPath,
        fileName: fileName,
        fileSize: fileSize,
        duration: duration,
      );
      if (!mounted) return false;
      if (!result.success) {
        _showChatError(result.errorMessage);
        return false;
      }
      _scrollToBottom();
      return true;
    } finally {
      _isSendingMessage = false;
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    if (_isSendingMessage) return;

    final sent = await _sendChatMessage(text);
    if (!mounted) return;
    if (sent && _messageController.text.trim() == text) {
      _messageController.clear();
    }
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
                          await _sendChatMessage(
                            '',
                            type: MessageType.image,
                            mediaPath: latestPhoto.path,
                          );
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
                            await _sendChatMessage(
                              '',
                              type: MessageType.image,
                              mediaPath: file.path,
                            );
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
                          await _sendChatMessage(
                            '',
                            type: MessageType.image,
                            mediaPath: file.path,
                          );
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
          await _sendChatMessage(
            '',
            type: MessageType.image,
            mediaPath: photo.path,
          );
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
      await _sendChatMessage(
        file.name,
        type: MessageType.file,
        fileName: file.name,
        fileSize: sizeStr,
        mediaPath: file.path,
      );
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

                      // Avatar & Profile Tap
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            final targetEmail =
                                currentChat?.peerEmail ?? widget.peerEmail;
                            if (targetEmail != null && targetEmail.isNotEmpty) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => laman_profil_user(
                                    userEmail: targetEmail,
                                  ),
                                ),
                              );
                            }
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  UserAvatar(
                                    avatarUrl: currentChat?.avatarUrl ??
                                        widget.avatarUrl,
                                    initials: currentChat?.avatarText ??
                                        widget.avatarText,
                                    size: 44,
                                    fontSize: 14,
                                    backgroundColor:
                                        currentChat?.avatarColor ??
                                            const Color(0xFF1E3A8A),
                                    border: Border.all(
                                      color: const Color(0xFF2563EB),
                                      width: 1.5,
                                    ),
                                  ),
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
                                        Flexible(
                                          child: Text(
                                            currentChat?.name ?? widget.name,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF162032),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: const Color(0xFF223048),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            currentChat?.tag ?? widget.tag,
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
                                            currentChat?.status ??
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
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            Text(
                              'Belum ada pesan dalam obrolan ini.\nKetuk salah satu sapaan di bawah untuk memulai!',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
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

              // Quick TikTok-style Greeting Chips for new/early chats
              if (messages.length <= 1)
                Container(
                  width: double.infinity,
                  color: const Color(0xFF0A0F1A),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final greeting in const [
                          '👋 Hai!',
                          '👋 Salam kenal!',
                          '☕ Lagi di kampus?',
                          '💬 Boleh ngobrol?',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                if (_activeChatId.isNotEmpty) {
                                  unawaited(_sendChatMessage(greeting));
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF131D33),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFF2563EB)
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Text(
                                  greeting,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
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
