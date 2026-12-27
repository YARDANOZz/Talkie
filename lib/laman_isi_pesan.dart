// ignore_for_file: camel_case_types

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talkie/laman_editor_media_chat.dart';
import 'package:talkie/laman_pratinjau_video_chat.dart';
import 'package:talkie/laman_profil_user.dart';
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/services/chat_media_service.dart';
import 'package:talkie/services/chat_store.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/sticker_store.dart';
import 'package:talkie/widgets/chat_media_viewer.dart';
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
  bool _pinToLatest = false;
  bool _isUserDragging = false;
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

    var fetched = await ChatStore.instance.fetchChatRoom(_activeChatId);
    if (!mounted) return;
    if (!fetched) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
      fetched = await ChatStore.instance.fetchChatRoom(_activeChatId);
      if (!mounted) return;
    }
    await ChatStore.instance.markAsRead(_activeChatId);
    if (!mounted) return;

    final chat = ChatStore.instance.getChatById(_activeChatId);
    final messages = chat?.messages ?? const <ChatMessage>[];
    _latestMessageId = messages.isEmpty ? null : messages.last.id;
    _hasLoadedInitialHistory = true;
    _pinToLatest = true;
    if (messages.isEmpty) {
      _hasPositionedInitialScroll = true;
      return;
    }
    _scheduleScroll(initialJump: true, followLatest: true);
  }

  void _handleChatStoreChanged() {
    if (!mounted) return;
    final chat = ChatStore.instance.getChatById(_activeChatId);
    if (chat == null) return;
    if (chat.unreadCount > 0 && _hasLoadedInitialHistory) {
      unawaited(ChatStore.instance.markAsRead(_activeChatId));
    }
    _handleMessagesForScroll(chat.messages);
  }

  void _handleMessagesForScroll(List<ChatMessage> messages) {
    final previousNewestId = _latestMessageId;
    final newestId = messages.isEmpty ? null : messages.last.id;
    if (!_hasLoadedInitialHistory) {
      _latestMessageId = newestId;
      return;
    }
    if (!_hasPositionedInitialScroll) {
      _latestMessageId = newestId;
      if (messages.isNotEmpty) {
        _scheduleScroll(initialJump: true, followLatest: true);
      } else {
        _hasPositionedInitialScroll = true;
      }
      return;
    }

    final hasNewMessage = newestId != null && newestId != previousNewestId;
    _latestMessageId = newestId;
    if (hasNewMessage &&
        !_isUserDragging &&
        (_pinToLatest || _isNearBottom() || _isAutoScrolling)) {
      _pinToLatest = true;
      _scheduleScroll(followLatest: true);
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null) {
        _isUserDragging = true;
      }
    } else if (notification is ScrollEndNotification) {
      _isUserDragging = false;
      _pinToLatest = _isNearBottom();
    } else if (notification is UserScrollNotification) {
      if (notification.direction == ScrollDirection.forward) {
        _pinToLatest = false;
      } else if (notification.direction == ScrollDirection.reverse) {
        final metrics = notification.metrics;
        if (metrics.hasContentDimensions &&
            metrics.maxScrollExtent - metrics.pixels <=
                _bottomFollowThreshold) {
          _pinToLatest = true;
        }
      } else if (notification.direction == ScrollDirection.idle) {
        _isUserDragging = false;
        _pinToLatest = _isNearBottom();
      }
    }
    return false;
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
    _pinToLatest = true;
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
    String? previewText,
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
        previewText: previewText,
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
                          await _openImageEditorFromFile(latestPhoto);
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
                            await _handleSelectedImageFile(file);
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
                          await _handleSelectedImageFile(file);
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
          await _handleSelectedImageFile(photo);
        }
      } catch (e) {
        debugPrint('Error kamera perangkat: $e');
      }
    }
  }

  // ===== 2. FILE / DOKUMEN =====
  Future<void> _handleFilePicker() async {
    const XTypeGroup typeGroup = XTypeGroup(
      label: 'Dokumen',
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
      ],
    );
    try {
      final XFile? file = await openFile(acceptedTypeGroups: [typeGroup]);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _showChatError('File kosong atau tidak dapat dibaca.');
        return;
      }
      await _uploadAndSendMedia(
        bytes: bytes,
        fileName: file.name,
        type: MessageType.file,
        text: file.name,
        fileSize: _formatFileSize(bytes.length),
        previewText: '📄 Dokumen: ${file.name}',
      );
    } catch (e) {
      _showChatError('Gagal memilih dokumen: $e');
    }
  }

  Future<void> _handleAudioPicker() async {
    const XTypeGroup typeGroup = XTypeGroup(
      label: 'Audio',
      extensions: <String>['mp3', 'wav', 'm4a', 'ogg', 'aac', 'opus', 'flac'],
    );
    try {
      final XFile? file = await openFile(acceptedTypeGroups: [typeGroup]);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _showChatError('File audio kosong atau tidak dapat dibaca.');
        return;
      }
      await _uploadAndSendMedia(
        bytes: bytes,
        fileName: file.name,
        type: MessageType.audio,
        fileSize: _formatFileSize(bytes.length),
        previewText: '🎵 Audio',
      );
    } catch (e) {
      _showChatError('Gagal memilih audio: $e');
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
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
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
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF334155),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 4,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.82,
                  children: [
                    _buildAttachmentOption(
                      icon: Icons.insert_drive_file_rounded,
                      label: 'Dokumen',
                      colors: [
                        const Color(0xFF8B5CF6),
                        const Color(0xFF6D28D9),
                      ],
                      onTap: () {
                        Navigator.pop(ctx);
                        _handleFilePicker();
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.photo_library_rounded,
                      label: 'Foto & video',
                      colors: [
                        const Color(0xFF3B82F6),
                        const Color(0xFF2563EB),
                      ],
                      onTap: () {
                        Navigator.pop(ctx);
                        _handleGalleryPicker();
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.camera_alt_rounded,
                      label: 'Kamera',
                      colors: [
                        const Color(0xFFF43F5E),
                        const Color(0xFFE11D48),
                      ],
                      onTap: () {
                        Navigator.pop(ctx);
                        _openCameraOptions();
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.headphones_rounded,
                      label: 'Audio',
                      colors: [
                        const Color(0xFFF97316),
                        const Color(0xFFEA580C),
                      ],
                      onTap: () {
                        Navigator.pop(ctx);
                        _handleAudioPicker();
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.poll_rounded,
                      label: 'Poll',
                      colors: [
                        const Color(0xFFEAB308),
                        const Color(0xFFCA8A04),
                      ],
                      onTap: () {
                        Navigator.pop(ctx);
                        _handleCreatePoll();
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.event_rounded,
                      label: 'Acara',
                      colors: [
                        const Color(0xFFEC4899),
                        const Color(0xFFDB2777),
                      ],
                      onTap: () {
                        Navigator.pop(ctx);
                        _handleCreateEvent();
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.add_reaction_rounded,
                      label: 'Stiker baru',
                      colors: [
                        const Color(0xFF10B981),
                        const Color(0xFF059669),
                      ],
                      onTap: () {
                        Navigator.pop(ctx);
                        _handleCreateSticker();
                      },
                    ),
                  ],
                ),
              ],
            ),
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
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              color: const Color(0xFFE2E8F0),
              fontSize: 11,
              height: 1.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ===== BUBBLE MEDIA WIDGETS =====
  Widget _buildFileBubble(ChatMessage msg, bool isMe) {
    return _ChatFileBubble(message: msg, isMe: isMe);
  }

  Widget _buildImageBubble(ChatMessage msg, bool isMe) {
    final mediaPath = msg.mediaPath ?? '';
    final hasMedia = mediaPath.isNotEmpty;
    final image = ChatMediaImage(
      path: mediaPath,
      width: double.infinity,
      height: 190,
      fit: BoxFit.cover,
      placeholder: _buildImagePlaceholder(),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasMedia)
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => laman_penampil_foto_chat(
                      mediaPath: mediaPath,
                      fileName: msg.fileName,
                      caption: msg.text,
                    ),
                  ),
                );
              },
              child: image,
            )
          else
            image,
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

  bool _isVideoFile(XFile file) {
    final mime = file.mimeType?.toLowerCase() ?? '';
    if (mime.startsWith('video/')) return true;
    final lower = file.name.toLowerCase();
    const exts = ['.mp4', '.mov', '.webm', '.m4v', '.3gp', '.mkv'];
    return exts.any(lower.endsWith);
  }

  String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  Future<bool> _uploadAndSendMedia({
    required Uint8List bytes,
    required String fileName,
    required MessageType type,
    String text = '',
    String? fileSize,
    String? duration,
    String? previewText,
  }) async {
    if (_activeChatId.isEmpty) {
      _showChatError('Obrolan belum siap.');
      return false;
    }
    if (_isSendingMessage) return false;
    if (bytes.isEmpty) {
      _showChatError('Media kosong atau tidak dapat dibaca.');
      return false;
    }
    if (bytes.length > 20 * 1024 * 1024) {
      _showChatError('Ukuran media maksimal 20 MB.');
      return false;
    }

    _isSendingMessage = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: const Color(0xFF0F1523),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Color(0xFF38BDF8),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  'Mengunggah media...',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    var success = false;
    String? error;
    try {
      final upload = await DatabaseApiService.instance.uploadChatMedia(
        bytes: bytes,
        fileName: fileName,
      );
      if (!mounted) return false;
      if (!upload.success || upload.mediaUrl == null) {
        error = upload.errorMessage ?? 'Gagal mengunggah media.';
      } else {
        final result = await ChatStore.instance.sendMessage(
          _activeChatId,
          text,
          type: type,
          mediaPath: upload.mediaUrl,
          fileName: upload.fileName ?? fileName,
          fileSize: fileSize ?? upload.fileSize,
          duration: duration,
          previewText: previewText,
        );
        if (!mounted) return false;
        if (!result.success) {
          error = result.errorMessage ?? 'Gagal mengirim pesan.';
        } else {
          success = true;
          _scrollToBottom();
        }
      }
    } catch (e) {
      error = 'Gagal mengunggah media: $e';
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      _isSendingMessage = false;
    }

    if (error != null && mounted) {
      _showChatError(error);
    }
    return success;
  }

  Future<void> _openImageEditorFromFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final name = file.path.split(Platform.pathSeparator).last;
      await _openImageEditor(bytes, name);
    } catch (e) {
      _showChatError('Gagal membuka foto: $e');
    }
  }

  Future<void> _handleSelectedImageFile(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      await _openImageEditor(bytes, file.name);
    } catch (e) {
      _showChatError('Gagal membuka foto: $e');
    }
  }

  Future<void> _openImageEditor(Uint8List bytes, String fileName) async {
    if (!mounted) return;
    final edited = await Navigator.push<ChatEditedImage>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            laman_editor_foto_chat(sourceBytes: bytes, fileName: fileName),
      ),
    );
    if (edited == null || !mounted) return;
    final caption = edited.caption.trim();
    await _uploadAndSendMedia(
      bytes: edited.bytes,
      fileName: edited.fileName,
      type: MessageType.image,
      text: caption,
      previewText: caption.isNotEmpty ? caption : null,
    );
  }

  Future<void> _handleVideoFile(XFile file) async {
    try {
      final length = await file.length();
      if (length > 20 * 1024 * 1024) {
        _showChatError('Ukuran video maksimal 20 MB.');
        return;
      }
      if (!mounted) return;
      final caption = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => laman_pratinjau_video_chat(
            videoPath: file.path,
            fileName: file.name,
          ),
        ),
      );
      if (caption == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final cleanCaption = caption.trim();
      await _uploadAndSendMedia(
        bytes: bytes,
        fileName: file.name,
        type: MessageType.video,
        text: cleanCaption,
        previewText: cleanCaption.isNotEmpty ? cleanCaption : null,
      );
    } catch (e) {
      _showChatError('Gagal membuka video: $e');
    }
  }

  Future<void> _handleGalleryPicker() async {
    try {
      List<XFile> files;
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        files = await ImagePicker().pickMultipleMedia(limit: 10);
      } else {
        const XTypeGroup typeGroup = XTypeGroup(
          label: 'Foto & Video',
          extensions: <String>[
            'jpg',
            'jpeg',
            'png',
            'webp',
            'gif',
            'bmp',
            'mp4',
            'mov',
            'webm',
            'm4v',
            '3gp',
            'mkv',
          ],
        );
        files = await openFiles(acceptedTypeGroups: [typeGroup]);
      }
      for (final file in files) {
        if (!mounted) return;
        if (_isVideoFile(file)) {
          await _handleVideoFile(file);
        } else {
          await _handleSelectedImageFile(file);
        }
      }
    } catch (e) {
      _showChatError('Gagal membuka galeri: $e');
    }
  }

  Future<XFile?> _pickSingleImageFile() async {
    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        return await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 95,
        );
      }
      const XTypeGroup typeGroup = XTypeGroup(
        label: 'Gambar',
        extensions: <String>['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'],
      );
      return await openFile(acceptedTypeGroups: [typeGroup]);
    } catch (e) {
      debugPrint('Talkie image pick skipped: $e');
      return null;
    }
  }

  Future<void> _handleCreateSticker() async {
    final file = await _pickSingleImageFile();
    if (file == null || !mounted) return;
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _showChatError('Gambar kosong atau tidak dapat dibaca.');
        return;
      }
      if (!mounted) return;
      final result = await Navigator.push<ChatEditedImage>(
        context,
        MaterialPageRoute(
          builder: (_) => laman_editor_foto_chat(
            sourceBytes: bytes,
            fileName: file.name,
            stickerMode: true,
          ),
        ),
      );
      if (result == null || !mounted) return;
      await StickerStore.instance.addStickerBytes(
        result.bytes,
        extension: result.extension,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stiker tersimpan di koleksi.',
            style: GoogleFonts.poppins(fontSize: 12.5),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF0F766E),
        ),
      );
    } catch (e) {
      _showChatError('Gagal membuat stiker: $e');
    }
  }

  Future<void> _sendStickerFromPath(String path) async {
    try {
      final bytes = await readBytesFromMediaPath(path);
      if (bytes == null || bytes.isEmpty) {
        _showChatError('Stiker tidak dapat dibaca.');
        return;
      }
      final name = path.split(RegExp(r'[\\/]')).last;
      final ext = name.contains('.') ? name.split('.').last : 'png';
      await _uploadAndSendMedia(
        bytes: bytes,
        fileName: name.contains('.') ? name : 'stiker.$ext',
        type: MessageType.sticker,
        previewText: 'Stiker',
      );
    } catch (e) {
      _showChatError('Gagal mengirim stiker.');
    }
  }

  void _openEmojiStickerSheet() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _EmojiStickerSheet(
          onEmojiSelected: _insertEmoji,
          onStickerTap: (path) {
            Navigator.of(sheetContext).pop();
            unawaited(_sendStickerFromPath(path));
          },
          onStickerDelete: (path) {
            unawaited(StickerStore.instance.deleteSticker(path));
          },
        );
      },
    );
  }

  void _insertEmoji(String emoji) {
    final text = _messageController.text;
    final selection = _messageController.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final newText = text.replaceRange(start, end, emoji);
    _messageController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  Future<void> _openCameraOptions() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
          decoration: const BoxDecoration(
            color: Color(0xFF0F1523),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0xFF1E293B), width: 1.2),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF334155),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _buildCameraChoiceTile(
                        icon: Icons.photo_camera_rounded,
                        title: 'Foto',
                        subtitle: 'Ambil gambar',
                        colors: const [Color(0xFF3B82F6), Color(0xFF2563EB)],
                        onTap: () => Navigator.pop(ctx, 'photo'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCameraChoiceTile(
                        icon: Icons.videocam_rounded,
                        title: 'Video',
                        subtitle: 'Rekam video',
                        colors: const [Color(0xFFF43F5E), Color(0xFFE11D48)],
                        onTap: () => Navigator.pop(ctx, 'video'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (choice == null || !mounted) return;
    if (choice == 'photo') {
      await _capturePhoto();
    } else {
      await _captureVideo();
    }
  }

  Widget _buildCameraChoiceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF131C2E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF25324A)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: colors),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8),
                      fontSize: 10.5,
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

  Future<void> _capturePhoto() async {
    if (!kIsWeb && Platform.isWindows) {
      await _handleCamera();
      return;
    }
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 92,
      );
      if (photo == null || !mounted) return;
      await _handleSelectedImageFile(photo);
    } catch (e) {
      _showChatError('Tidak dapat membuka kamera: $e');
    }
  }

  Future<void> _captureVideo() async {
    if (!kIsWeb && Platform.isWindows) {
      try {
        await Process.run('cmd', ['/c', 'start', 'microsoft.windows.camera:']);
      } catch (_) {}
      if (!mounted) return;
      _showChatError('Rekam video di Kamera Windows lalu pilih file videonya.');
      await _pickVideoFileFromDevice();
      return;
    }
    try {
      final video = await ImagePicker().pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 3),
      );
      if (video == null || !mounted) return;
      await _handleVideoFile(video);
    } catch (e) {
      _showChatError('Tidak dapat merekam video: $e');
    }
  }

  Future<void> _pickVideoFileFromDevice() async {
    const XTypeGroup videoGroup = XTypeGroup(
      label: 'Video',
      extensions: <String>['mp4', 'mov', 'webm', 'm4v', '3gp', 'mkv'],
    );
    try {
      final file = await openFile(acceptedTypeGroups: [videoGroup]);
      if (file == null || !mounted) return;
      await _handleVideoFile(file);
    } catch (e) {
      _showChatError('Gagal memilih video: $e');
    }
  }

  Widget _buildDeliveryStatusIcon(MessageDeliveryStatus status) {
    final isRead = status == MessageDeliveryStatus.read;
    final isDelivered = status == MessageDeliveryStatus.delivered;
    return Icon(
      isDelivered || isRead ? Icons.done_all_rounded : Icons.done_rounded,
      size: 14,
      color: isRead ? const Color(0xFF38BDF8) : const Color(0xFF9CA3AF),
    );
  }

  Future<void> _handleCreatePoll() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _ChatPollComposerSheet(),
    );
    if (result == null || !mounted) return;
    final question = (result['question'] ?? '').toString().trim();
    if (question.isEmpty) return;
    await _sendChatMessage(
      jsonEncode(result),
      type: MessageType.poll,
      previewText: '📊 Poll: $question',
    );
  }

  Future<void> _handleCreateEvent() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _ChatEventComposerSheet(),
    );
    if (result == null || !mounted) return;
    final title = (result['title'] ?? '').toString().trim();
    if (title.isEmpty) return;
    await _sendChatMessage(
      jsonEncode(result),
      type: MessageType.event,
      previewText: '📅 Acara: $title',
    );
  }

  Widget _buildVideoBubble(ChatMessage msg, bool isMe) {
    final path = msg.mediaPath ?? '';
    final fileName = msg.fileName ?? 'video.mp4';
    final hasMedia = path.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasMedia)
            ChatVideoThumbnail(
              mediaPath: path,
              fileName: fileName,
              height: 190,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => laman_penampil_video_chat(
                      mediaPath: path,
                      fileName: fileName,
                    ),
                  ),
                );
              },
            )
          else
            Container(
              width: double.infinity,
              height: 150,
              color: const Color(0xFF1E293B),
              alignment: Alignment.center,
              child: const Icon(
                Icons.videocam_off_rounded,
                color: Color(0xFF94A3B8),
                size: 36,
              ),
            ),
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

  Widget _buildAudioBubble(ChatMessage msg, bool isMe) {
    final path = msg.mediaPath ?? '';
    if (path.isEmpty) {
      return Text(
        '🎵 Audio tidak tersedia',
        style: GoogleFonts.poppins(
          fontSize: 12.5,
          color: isMe ? Colors.white : const Color(0xFFE2E8F0),
        ),
      );
    }
    return ChatAudioBubble(
      mediaPath: path,
      fileName: msg.fileName ?? 'audio',
      duration: msg.duration,
      isMe: isMe,
    );
  }

  Widget _buildStickerBubble(ChatMessage msg, bool isMe) {
    final path = msg.mediaPath ?? '';
    final preview = ChatMediaImage(
      path: path,
      width: 138,
      height: 138,
      fit: BoxFit.contain,
      placeholder: Container(
        width: 138,
        height: 138,
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.emoji_emotions_outlined,
          color: Color(0xFF94A3B8),
          size: 38,
        ),
      ),
    );
    return GestureDetector(
      onTap: path.isEmpty
          ? null
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => laman_penampil_foto_chat(
                    mediaPath: path,
                    fileName: msg.fileName ?? 'stiker.png',
                  ),
                ),
              );
            },
      onLongPress: () => _showStickerMessageOptions(msg),
      child: preview,
    );
  }

  void _showStickerMessageOptions(ChatMessage msg) {
    final path = msg.mediaPath ?? '';
    if (path.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F1523),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.bookmark_add_outlined,
                    color: Color(0xFF38BDF8),
                  ),
                  title: Text(
                    'Simpan ke stiker saya',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final bytes = await readBytesFromMediaPath(path);
                    if (bytes == null || bytes.isEmpty) {
                      _showChatError('Stiker tidak dapat dibaca.');
                      return;
                    }
                    final name = msg.fileName ?? 'stiker.png';
                    final ext = name.contains('.')
                        ? name.split('.').last
                        : 'png';
                    await StickerStore.instance.addStickerBytes(
                      bytes,
                      extension: ext,
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Stiker disimpan.',
                          style: GoogleFonts.poppins(fontSize: 12.5),
                        ),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: const Color(0xFF0F766E),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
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
                                  builder: (context) =>
                                      laman_profil_user(userEmail: targetEmail),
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
                                    avatarUrl:
                                        currentChat?.avatarUrl ??
                                        widget.avatarUrl,
                                    initials:
                                        currentChat?.avatarText ??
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
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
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
                child: NotificationListener<ScrollNotification>(
                  onNotification: _handleScrollNotification,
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
                        final isSticker = msg.type == MessageType.sticker;
                        final isMedia =
                            msg.type == MessageType.image ||
                            msg.type == MessageType.video;
                        final isRich =
                            msg.type == MessageType.poll ||
                            msg.type == MessageType.event;

                        Widget contentWidget;
                        if (msg.type == MessageType.image) {
                          contentWidget = _buildImageBubble(msg, isMe);
                        } else if (msg.type == MessageType.video) {
                          contentWidget = _buildVideoBubble(msg, isMe);
                        } else if (msg.type == MessageType.audio) {
                          contentWidget = _buildAudioBubble(msg, isMe);
                        } else if (msg.type == MessageType.file) {
                          contentWidget = _buildFileBubble(msg, isMe);
                        } else if (msg.type == MessageType.sticker) {
                          contentWidget = _buildStickerBubble(msg, isMe);
                        } else if (msg.type == MessageType.poll) {
                          contentWidget = _ChatPollCard(
                            chatId: _activeChatId,
                            messageId: msg.id,
                            payload: msg.text,
                            initialVotes: msg.pollVotes,
                            initialVote: msg.pollVote,
                          );
                        } else if (msg.type == MessageType.event) {
                          contentWidget = _ChatEventCard(payload: msg.text);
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

                        Widget metaRow = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              time,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: isMe
                                    ? Colors.white.withValues(alpha: 0.78)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 4),
                              _buildDeliveryStatusIcon(msg.deliveryStatus),
                            ],
                          ],
                        );
                        if (isSticker) {
                          metaRow = Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xE6080C14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: metaRow,
                          );
                        }

                        return Align(
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.78,
                            ),
                            padding: isSticker
                                ? EdgeInsets.zero
                                : isMedia
                                ? const EdgeInsets.all(6)
                                : isRich
                                ? const EdgeInsets.all(10)
                                : const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                            decoration: isSticker
                                ? null
                                : BoxDecoration(
                                    color: isRich
                                        ? const Color(0xFF0F1523)
                                        : isMe
                                        ? const Color(0xFF2563EB)
                                        : const Color(0xFF101725),
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(18),
                                      topRight: const Radius.circular(18),
                                      bottomLeft: Radius.circular(
                                        isMe ? 18 : 4,
                                      ),
                                      bottomRight: Radius.circular(
                                        isMe ? 4 : 18,
                                      ),
                                    ),
                                    border: (isMe && !isRich)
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
                                metaRow,
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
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
                              // Smile Emoji & Sticker Icon
                              GestureDetector(
                                onTap: _openEmojiStickerSheet,
                                behavior: HitTestBehavior.opaque,
                                child: const Icon(
                                  Icons.sentiment_satisfied_alt_outlined,
                                  size: 20,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Camera Icon (Foto / Video)
                              GestureDetector(
                                onTap: _openCameraOptions,
                                behavior: HitTestBehavior.opaque,
                                child: const Icon(
                                  Icons.camera_alt_outlined,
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

// ===== FILE BUBBLE (UNDUH KE PERANGKAT) =====
class _ChatFileBubble extends StatefulWidget {
  const _ChatFileBubble({required this.message, required this.isMe});

  final ChatMessage message;
  final bool isMe;

  @override
  State<_ChatFileBubble> createState() => _ChatFileBubbleState();
}

class _ChatFileBubbleState extends State<_ChatFileBubble> {
  bool _busy = false;
  bool _saved = false;

  Future<void> _download() async {
    if (_busy) return;
    final msg = widget.message;
    final fileName =
        msg.fileName ?? (msg.text.isNotEmpty ? msg.text : 'Dokumen');
    setState(() => _busy = true);
    try {
      final bytes = await readBytesFromMediaPath(msg.mediaPath);
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'File tidak tersedia untuk diunduh.',
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
        return;
      }
      final location = await saveBytesToDevice(
        bytes: bytes,
        fileName: fileName,
        mimeType: guessMimeType(fileName),
      );
      if (!mounted) return;
      setState(() => _saved = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'File disimpan di $location',
            style: GoogleFonts.poppins(fontSize: 12.5),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF0F766E),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan file: $e',
            style: GoogleFonts.poppins(fontSize: 12.5),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final isMe = widget.isMe;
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

    return GestureDetector(
      onTap: _download,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 232,
        child: Container(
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
                  ext.length > 4 ? ext.substring(0, 4) : ext,
                  style: GoogleFonts.poppins(
                    color: extColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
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
                      _saved
                          ? '${msg.fileSize ?? ""} • Tersimpan di perangkat'
                          : '${msg.fileSize ?? "File"} • Ketuk untuk mengunduh',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: isMe
                            ? Colors.white.withValues(alpha: 0.75)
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
                  color: isMe
                      ? const Color(0xFF2563EB)
                      : const Color(0xFF162032),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: _busy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _saved ? Icons.check_rounded : Icons.download_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===== EMOJI & STIKER SHEET =====
class _EmojiStickerSheet extends StatefulWidget {
  const _EmojiStickerSheet({
    required this.onEmojiSelected,
    required this.onStickerTap,
    required this.onStickerDelete,
  });

  final void Function(String emoji) onEmojiSelected;
  final void Function(String path) onStickerTap;
  final void Function(String path) onStickerDelete;

  @override
  State<_EmojiStickerSheet> createState() => _EmojiStickerSheetState();
}

class _EmojiStickerSheetState extends State<_EmojiStickerSheet> {
  int _tab = 0;

  static const List<String> _emojis = [
    '😀',
    '😃',
    '😄',
    '😁',
    '😆',
    '😅',
    '😂',
    '🤣',
    '😊',
    '😇',
    '🙂',
    '🙃',
    '😉',
    '😌',
    '😍',
    '🥰',
    '😘',
    '😗',
    '😚',
    '😋',
    '😛',
    '😝',
    '😜',
    '🤪',
    '🤨',
    '🧐',
    '🤓',
    '😎',
    '🥳',
    '😏',
    '😒',
    '😞',
    '😔',
    '😟',
    '😕',
    '🙁',
    '😣',
    '😖',
    '😫',
    '😩',
    '🥺',
    '😢',
    '😭',
    '😤',
    '😠',
    '😡',
    '🤬',
    '🤯',
    '😳',
    '🥵',
    '🥶',
    '😱',
    '😨',
    '😰',
    '😥',
    '😓',
    '🤗',
    '🤔',
    '🤭',
    '🤫',
    '🤥',
    '😶',
    '😐',
    '😑',
    '😬',
    '🙄',
    '😯',
    '😦',
    '😧',
    '😮',
    '😲',
    '🥱',
    '😴',
    '🤤',
    '😪',
    '😵',
    '🤐',
    '🥴',
    '🤢',
    '🤮',
    '🤧',
    '😷',
    '🤒',
    '🤕',
    '🤑',
    '🤠',
    '😈',
    '👻',
    '💀',
    '👽',
    '🤖',
    '🎃',
    '😺',
    '😸',
    '😹',
    '😻',
    '❤️',
    '🧡',
    '💛',
    '💚',
    '💙',
    '💜',
    '🖤',
    '🤍',
    '💔',
    '❣️',
    '💕',
    '💞',
    '💓',
    '💗',
    '💖',
    '💘',
    '👍',
    '👎',
    '👌',
    '✌️',
    '🤞',
    '🤟',
    '🤘',
    '👏',
    '🙌',
    '🤝',
    '🙏',
    '💪',
    '🔥',
    '✨',
    '🎉',
    '🎊',
    '🌹',
    '🌸',
    '🌼',
    '🌻',
    '🍀',
    '⭐',
    '🌙',
    '☀️',
  ];

  @override
  void initState() {
    super.initState();
    unawaited(StickerStore.instance.ensureLoaded());
  }

  Future<void> _confirmDelete(String path) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F1523),
        title: Text(
          'Hapus stiker?',
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 15),
        ),
        content: Text(
          'Stiker ini akan dihapus dari koleksi tersimpan.',
          style: GoogleFonts.poppins(
            color: const Color(0xFF94A3B8),
            fontSize: 12.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.poppins(color: const Color(0xFF94A3B8)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Hapus',
              style: GoogleFonts.poppins(color: const Color(0xFFF87171)),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      widget.onStickerDelete(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.52;
    return Container(
      height: height.clamp(340.0, 480.0),
      decoration: const BoxDecoration(
        color: Color(0xFF0F1523),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1.2)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF334155),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTabButton('Emoji', 0),
                const SizedBox(width: 20),
                AnimatedBuilder(
                  animation: StickerStore.instance,
                  builder: (context, _) {
                    final count = StickerStore.instance.stickerPaths.length;
                    return _buildTabButton(
                      count > 0 ? 'Stiker ($count)' : 'Stiker',
                      1,
                    );
                  },
                ),
              ],
            ),
            const Divider(color: Color(0xFF1E293B), height: 1),
            Expanded(
              child: _tab == 0 ? _buildEmojiGrid() : _buildStickerGrid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, int index) {
    final active = _tab == index;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                color: active
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFF94A3B8),
                fontSize: 13,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: active ? 32 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: const Color(0xFF38BDF8),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmojiGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: _emojis.length,
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () => widget.onEmojiSelected(_emojis[index]),
          behavior: HitTestBehavior.opaque,
          child: Center(
            child: Text(_emojis[index], style: const TextStyle(fontSize: 24)),
          ),
        );
      },
    );
  }

  Widget _buildStickerGrid() {
    return AnimatedBuilder(
      animation: StickerStore.instance,
      builder: (context, _) {
        final paths = StickerStore.instance.stickerPaths;
        if (paths.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Belum ada stiker tersimpan.\nBuat lewat tombol + → Stiker baru, atau simpan dari foto/stiker di chat.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: const Color(0xFF64748B),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          itemCount: paths.length,
          itemBuilder: (context, index) {
            final path = paths[index];
            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => widget.onStickerTap(path),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ChatMediaImage(
                        path: path,
                        fit: BoxFit.contain,
                        placeholder: Container(
                          color: const Color(0xFF131C2E),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.emoji_emotions_outlined,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: () => _confirmDelete(path),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: const Color(0xCC080C14),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF334155)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ===== POLL COMPOSER & CARD =====
InputDecoration _chatSheetInputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.poppins(
      color: const Color(0xFF64748B),
      fontSize: 12.5,
    ),
    filled: true,
    fillColor: const Color(0xFF0B101C),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF1E293B)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF38BDF8)),
    ),
  );
}

class _ChatPollComposerSheet extends StatefulWidget {
  const _ChatPollComposerSheet();

  @override
  State<_ChatPollComposerSheet> createState() => _ChatPollComposerSheetState();
}

class _ChatPollComposerSheetState extends State<_ChatPollComposerSheet> {
  final TextEditingController _questionCtrl = TextEditingController();
  final List<TextEditingController> _optionCtrls = [
    TextEditingController(),
    TextEditingController(),
  ];
  String? _error;

  @override
  void dispose() {
    _questionCtrl.dispose();
    for (final ctrl in _optionCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optionCtrls.length >= 4) return;
    setState(() => _optionCtrls.add(TextEditingController()));
  }

  void _removeOption(int index) {
    if (_optionCtrls.length <= 2) return;
    setState(() {
      _optionCtrls.removeAt(index).dispose();
    });
  }

  void _submit() {
    final question = _questionCtrl.text.trim();
    final options = _optionCtrls
        .map((ctrl) => ctrl.text.trim())
        .where((opt) => opt.isNotEmpty)
        .toList();
    if (question.isEmpty) {
      setState(() => _error = 'Pertanyaan poll wajib diisi.');
      return;
    }
    if (options.length < 2) {
      setState(() => _error = 'Isi minimal 2 opsi jawaban.');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'question': question,
      'options': options,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF0F1523),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1.2)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                    const Icon(
                      Icons.poll_rounded,
                      color: Color(0xFFEAB308),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Buat Poll',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _questionCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  cursorColor: const Color(0xFF38BDF8),
                  decoration: _chatSheetInputDecoration(
                    'Tulis pertanyaan poll...',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Opsi jawaban',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF94A3B8),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _optionCtrls.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0xFF162032),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${i + 1}',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF38BDF8),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _optionCtrls[i],
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 12.5,
                            ),
                            cursorColor: const Color(0xFF38BDF8),
                            decoration: _chatSheetInputDecoration(
                              'Opsi ${i + 1}',
                            ),
                          ),
                        ),
                        if (_optionCtrls.length > 2) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Color(0xFF94A3B8),
                              size: 18,
                            ),
                            onPressed: () => _removeOption(i),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (_optionCtrls.length < 4)
                  TextButton.icon(
                    onPressed: _addOption,
                    icon: const Icon(
                      Icons.add_rounded,
                      color: Color(0xFF38BDF8),
                      size: 18,
                    ),
                    label: Text(
                      'Tambah opsi',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF38BDF8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _error!,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFFF87171),
                      fontSize: 11.5,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _submit,
                    child: Text(
                      'Kirim Poll',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatPollCard extends StatefulWidget {
  const _ChatPollCard({
    required this.chatId,
    required this.messageId,
    required this.payload,
    required this.initialVotes,
    required this.initialVote,
  });

  final String chatId;
  final String messageId;
  final String payload;
  final Map<int, int> initialVotes;
  final int? initialVote;

  @override
  State<_ChatPollCard> createState() => _ChatPollCardState();
}

class _ChatPollCardState extends State<_ChatPollCard> {
  late Map<int, int> _votes;
  int? _selected;
  int? _votingIndex;
  bool _isVoting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _votes = Map<int, int>.from(widget.initialVotes);
    _selected = widget.initialVote;
  }

  @override
  void didUpdateWidget(covariant _ChatPollCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isVoting) return;
    if (oldWidget.messageId != widget.messageId) {
      _votes = Map<int, int>.from(widget.initialVotes);
      _selected = widget.initialVote;
      _error = null;
      return;
    }
    if (widget.initialVote != oldWidget.initialVote ||
        !_sameVotes(widget.initialVotes, oldWidget.initialVotes)) {
      _votes = Map<int, int>.from(widget.initialVotes);
      _selected = widget.initialVote;
    }
  }

  bool _sameVotes(Map<int, int> a, Map<int, int> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  Map<String, dynamic> _decode() {
    try {
      final decoded = jsonDecode(widget.payload);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return const {};
  }

  Future<void> _handleVote(int index) async {
    if (_isVoting) return;
    setState(() {
      _isVoting = true;
      _votingIndex = index;
      _error = null;
    });
    final result = await ChatStore.instance.voteOnPoll(
      chatId: widget.chatId,
      messageId: widget.messageId,
      optionIndex: index,
    );
    if (!mounted) return;
    setState(() {
      _isVoting = false;
      _votingIndex = null;
      if (result.success) {
        _votes = Map<int, int>.from(result.votes);
        _selected = result.myVote ?? index;
      } else {
        _error = result.errorMessage ?? 'Gagal menyimpan pilihan polling.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _decode();
    final question = (data['question'] ?? '').toString();
    final rawOptions = data['options'];
    final options = rawOptions is List
        ? rawOptions.map((e) => e.toString()).toList()
        : <String>[];
    if (question.isEmpty || options.isEmpty) {
      return Text(
        widget.payload,
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
      );
    }
    final totalVotes = _votes.values.fold<int>(0, (sum, count) => sum + count);
    return SizedBox(
      width: 232,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.poll_rounded,
                color: Color(0xFFEAB308),
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'POLL',
                style: GoogleFonts.poppins(
                  color: const Color(0xFFEAB308),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: GestureDetector(
                onTap: _isVoting ? null : () => _handleVote(i),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _selected == i
                        ? const Color(0xFF1E3A8A)
                        : ((_votes[i] ?? 0) > 0
                              ? const Color(0xFF16233A)
                              : const Color(0xFF131C2E)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _selected == i
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFF24324A),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          options[i],
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if ((_votes[i] ?? 0) > 0) ...[
                        Text(
                          '${_votes[i]} suara',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF94A3B8),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (_isVoting && _votingIndex == i)
                        const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF38BDF8),
                          ),
                        )
                      else
                        Icon(
                          _selected == i
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 17,
                          color: _selected == i
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF64748B),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          Text(
            _error ??
                (_selected != null
                    ? 'Pilihanmu tersimpan • $totalVotes suara'
                    : (totalVotes > 0
                          ? '$totalVotes suara'
                          : 'Ketuk salah satu opsi untuk memilih.')),
            style: GoogleFonts.poppins(
              color: _error != null
                  ? const Color(0xFFF87171)
                  : const Color(0xFF64748B),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// ===== EVENT COMPOSER & CARD =====
const List<String> _indoMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const List<String> _indoWeekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

String _formatIndoDate(DateTime dt) {
  return '${_indoWeekdays[dt.weekday - 1]}, ${dt.day} ${_indoMonths[dt.month - 1]} ${dt.year}';
}

String _formatIndoTime(DateTime dt) {
  return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

String _formatIndoDateTime(DateTime dt) {
  return '${_formatIndoDate(dt)} • ${_formatIndoTime(dt)}';
}

ThemeData _chatPickerTheme() {
  return ThemeData.dark().copyWith(
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF38BDF8),
      surface: Color(0xFF0F1523),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF0F1523)),
  );
}

class _ChatEventComposerSheet extends StatefulWidget {
  const _ChatEventComposerSheet();

  @override
  State<_ChatEventComposerSheet> createState() =>
      _ChatEventComposerSheetState();
}

class _ChatEventComposerSheetState extends State<_ChatEventComposerSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _locationCtrl = TextEditingController();
  DateTime _start = DateTime.now().add(const Duration(hours: 1));
  DateTime? _end;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
      builder: (ctx, child) => Theme(data: _chatPickerTheme(), child: child!),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
      builder: (ctx, child) => Theme(data: _chatPickerTheme(), child: child!),
    );
    if (time == null || !mounted) return;
    setState(() {
      _start = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (_end != null && !_end!.isAfter(_start)) {
        _end = null;
      }
      _error = null;
    });
  }

  Future<void> _pickEndDateTime() async {
    final initial = _end ?? _start.add(const Duration(hours: 1));
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(_start) ? _start : initial,
      firstDate: DateTime(_start.year, _start.month, _start.day),
      lastDate: DateTime(now.year + 3),
      builder: (ctx, child) => Theme(data: _chatPickerTheme(), child: child!),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      builder: (ctx, child) => Theme(data: _chatPickerTheme(), child: child!),
    );
    if (time == null || !mounted) return;
    setState(() {
      _end = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _error = null;
    });
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Nama acara wajib diisi.');
      return;
    }
    if (_end != null && !_end!.isAfter(_start)) {
      setState(() => _error = 'Waktu selesai harus setelah waktu mulai.');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'title': title,
      'description': _descCtrl.text.trim(),
      'start': _start.toIso8601String(),
      'end': _end?.toIso8601String(),
      'location': _locationCtrl.text.trim(),
    });
  }

  Widget _buildDateTimeButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: const Color(0xFF0B101C),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          side: const BorderSide(color: Color(0xFF1E293B)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Icon(icon, size: 15, color: const Color(0xFF38BDF8)),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 10.5),
        ),
        onPressed: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF0F1523),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1.2)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                    const Icon(
                      Icons.event_rounded,
                      color: Color(0xFFEC4899),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Buat Acara',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _titleCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  cursorColor: const Color(0xFF38BDF8),
                  decoration: _chatSheetInputDecoration('Nama acara'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descCtrl,
                  maxLines: 2,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 12.5,
                  ),
                  cursorColor: const Color(0xFF38BDF8),
                  decoration: _chatSheetInputDecoration('Deskripsi (opsional)'),
                ),
                const SizedBox(height: 14),
                Text(
                  'Mulai',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF94A3B8),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _buildDateTimeButton(
                      icon: Icons.calendar_today_rounded,
                      label: _formatIndoDate(_start),
                      onTap: _pickStartDateTime,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 96,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF0B101C),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          side: const BorderSide(color: Color(0xFF1E293B)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(
                          Icons.schedule_rounded,
                          size: 15,
                          color: Color(0xFF38BDF8),
                        ),
                        label: Text(
                          _formatIndoTime(_start),
                          style: GoogleFonts.poppins(fontSize: 10.5),
                        ),
                        onPressed: _pickStartDateTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_end == null)
                  TextButton.icon(
                    onPressed: _pickEndDateTime,
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      color: Color(0xFF38BDF8),
                      size: 18,
                    ),
                    label: Text(
                      'Tambah waktu selesai',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF38BDF8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      _buildDateTimeButton(
                        icon: Icons.event_available_rounded,
                        label:
                            'Selesai: ${_formatIndoDate(_end!)} ${_formatIndoTime(_end!)}',
                        onTap: _pickEndDateTime,
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFF94A3B8),
                          size: 18,
                        ),
                        onPressed: () => setState(() => _end = null),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: _locationCtrl,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 12.5,
                  ),
                  cursorColor: const Color(0xFF38BDF8),
                  decoration: _chatSheetInputDecoration('Lokasi (opsional)'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFFF87171),
                      fontSize: 11.5,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFEC4899),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _submit,
                    child: Text(
                      'Kirim Acara',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatEventCard extends StatelessWidget {
  const _ChatEventCard({required this.payload});

  final String payload;

  Map<String, dynamic> _decode() {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return const {};
  }

  @override
  Widget build(BuildContext context) {
    final data = _decode();
    final title = (data['title'] ?? '').toString();
    final description = (data['description'] ?? '').toString();
    final location = (data['location'] ?? '').toString();
    final start = DateTime.tryParse((data['start'] ?? '').toString());
    final end = DateTime.tryParse((data['end'] ?? '').toString());
    if (title.isEmpty) {
      return Text(
        payload,
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
      );
    }
    return SizedBox(
      width: 232,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_rounded,
                color: Color(0xFFEC4899),
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'ACARA',
                style: GoogleFonts.poppins(
                  color: const Color(0xFFEC4899),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              style: GoogleFonts.poppins(
                color: const Color(0xFFCBD5E1),
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
          if (start != null) ...[
            const SizedBox(height: 10),
            _buildInfoRow(Icons.schedule_rounded, _formatIndoDateTime(start)),
          ],
          if (end != null) ...[
            const SizedBox(height: 4),
            _buildInfoRow(
              Icons.event_available_rounded,
              'Selesai ${_formatIndoDateTime(end)}',
            ),
          ],
          if (location.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildInfoRow(Icons.location_on_outlined, location),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF38BDF8)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              color: const Color(0xFFCBD5E1),
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
