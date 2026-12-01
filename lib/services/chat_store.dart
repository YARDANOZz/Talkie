// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:talkie/models/chat_model.dart';

class ChatStore extends ChangeNotifier {
  static final ChatStore _instance = ChatStore._internal();
  static ChatStore get instance => _instance;

  ChatStore._internal() {
    _initSeedData();
  }

  final List<ChatRoom> _chats = [];

  List<ChatRoom> get chats => List.unmodifiable(_chats);

  int get totalUnread => _chats.fold(0, (sum, c) => sum + c.unreadCount);

  void _initSeedData() {
    // 1 Chat awal dengan 1 isi pesan awal
    final seedChat = ChatRoom(
      id: 'chat_seed_1',
      name: 'Anonim #284',
      tag: 'Teknik',
      tagColor: const Color(0xFF38BDF8),
      avatarText: 'TS',
      avatarColor: const Color(0xFF1E3A8A),
      status: 'Aktif 5 menit lalu • Enkripsi Anonim',
      hasMegaphone: true,
      hasOnlineDot: true,
      isAnonim: true,
      isTeman: false,
      unreadCount: 0,
      lastMessage: 'Hai! Boleh kenalan atau cerita-cerita santai gak nih? Lagi butuh teman ngobrol.',
      lastTime: '14:15',
      messages: [
        ChatMessage(
          id: 'msg_seed_1',
          isMe: false,
          text: 'Hai! Boleh kenalan atau cerita-cerita santai gak nih? Lagi butuh teman ngobrol.',
          time: '14:15',
        ),
      ],
    );

    _chats.add(seedChat);
  }

  ChatRoom? getChatById(String id) {
    try {
      return _chats.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // Buat obrolan baru dengan pesan pertama
  ChatRoom createChat({
    required String name,
    required String tag,
    required String initialMessage,
    bool isAnonim = true,
    bool isTeman = false,
  }) {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final id = 'chat_${now.millisecondsSinceEpoch}';

    String avatarText = 'AN';
    final trimmedName = name.trim();
    if (trimmedName.isNotEmpty) {
      final parts = trimmedName.split(' ');
      if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
        avatarText = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      } else if (trimmedName.length >= 2) {
        avatarText = trimmedName.substring(0, 2).toUpperCase();
      } else {
        avatarText = trimmedName.toUpperCase();
      }
    }

    final newChat = ChatRoom(
      id: id,
      name: trimmedName.isEmpty
          ? (isAnonim
                ? 'Anonim #${now.millisecondsSinceEpoch % 1000}'
                : 'Teman Talkie')
          : trimmedName,
      tag: tag.trim().isNotEmpty ? tag.trim() : (isAnonim ? 'Curhat' : 'Teman'),
      tagColor: isAnonim ? const Color(0xFF38BDF8) : const Color(0xFF10B981),
      avatarText: avatarText,
      avatarColor: isAnonim ? const Color(0xFF1E3A8A) : const Color(0xFF0F766E),
      status: 'Aktif baru saja • Enkripsi Anonim',
      hasMegaphone: isAnonim,
      hasOnlineDot: true,
      isAnonim: isAnonim,
      isTeman: isTeman,
      unreadCount: 0,
      lastMessage: initialMessage.trim(),
      lastTime: timeStr,
      messages: [
        ChatMessage(
          id: 'msg_${now.millisecondsSinceEpoch}',
          isMe: true,
          text: initialMessage.trim(),
          time: timeStr,
        ),
      ],
    );

    _chats.insert(0, newChat);
    notifyListeners();
    return newChat;
  }

  // Kirim pesan ke obrolan yang sedang aktif (teks / media)
  ChatMessage sendMessage(
    String chatId,
    String text, {
    MessageType type = MessageType.text,
    String? mediaPath,
    String? fileName,
    String? fileSize,
    String? duration,
  }) {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final newMsg = ChatMessage(
      id: 'msg_${now.millisecondsSinceEpoch}',
      isMe: true,
      text: text.trim(),
      time: timeStr,
      type: type,
      mediaPath: mediaPath,
      fileName: fileName,
      fileSize: fileSize,
      duration: duration,
    );

    String preview = text.trim();
    if (type == MessageType.image) {
      preview = '📷 Foto';
    } else if (type == MessageType.audio) {
      preview = '🎵 Audio (${duration ?? "Musik"})';
    } else if (type == MessageType.file) {
      preview = '📄 Dokumen: ${fileName ?? "File"}';
    }

    final chatIndex = _chats.indexWhere((c) => c.id == chatId);
    if (chatIndex != -1) {
      final chat = _chats[chatIndex];
      chat.messages.add(newMsg);
      chat.lastMessage = preview.isNotEmpty ? preview : 'Pesan baru';
      chat.lastTime = timeStr;

      // Pindahkan chat ini ke paling atas daftar obrolan
      if (chatIndex > 0) {
        _chats.removeAt(chatIndex);
        _chats.insert(0, chat);
      }
      notifyListeners();
    } else {
      // Jika chatId tidak ditemukan, tambahkan pesan ke chat pertama jika ada
      if (_chats.isNotEmpty) {
        _chats[0].messages.add(newMsg);
        _chats[0].lastMessage = preview.isNotEmpty ? preview : 'Pesan baru';
        _chats[0].lastTime = timeStr;
        notifyListeners();
      }
    }

    return newMsg;
  }

  void markAsRead(String chatId) {
    final chatIndex = _chats.indexWhere((c) => c.id == chatId);
    if (chatIndex != -1 && _chats[chatIndex].unreadCount > 0) {
      _chats[chatIndex].unreadCount = 0;
      notifyListeners();
    }
  }
}
