// ignore_for_file: camel_case_types

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/user_session.dart';

class ChatStore extends ChangeNotifier {
  static final ChatStore _instance = ChatStore._internal();
  static ChatStore get instance => _instance;

  ChatStore._internal();

  final List<ChatRoom> _chats = [];
  Timer? _syncTimer;
  int _requestGeneration = 0;
  int _mutationVersion = 0;
  final Map<String, int> _readVersions = {};
  final Set<String> _pendingChatOpens = {};
  final Set<String> _pendingMessageSends = {};
  final Set<String> _pendingReads = {};

  List<ChatRoom> get chats => List.unmodifiable(_chats);

  int get totalUnread => _chats.fold(0, (sum, c) => sum + c.unreadCount);

  void startRealtimeSync({Duration interval = const Duration(seconds: 4)}) {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(interval, (_) {
      unawaited(fetchFromServer());
    });
  }

  void stopRealtimeSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  void clearSessionState() {
    stopRealtimeSync();
    _requestGeneration++;
    _mutationVersion++;
    _readVersions.clear();
    _chats.clear();
    _pendingChatOpens.clear();
    _pendingMessageSends.clear();
    _pendingReads.clear();
    notifyListeners();
  }

  bool _isSessionCurrent(String email, String? uid) {
    return UserSession.instance.email == email &&
        UserSession.instance.firebaseUid == uid;
  }

  Future<void> fetchFromServer() async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;
    final requestMutationVersion = _mutationVersion;
    final readVersionSnapshot = Map<String, int>.from(_readVersions);
    final remoteChats = await DatabaseApiService.instance.fetchChats(
      viewerEmail: requestEmail,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return;
    }
    if (remoteChats != null) {
      if (_mutationVersion != requestMutationVersion) return;
      for (final room in remoteChats) {
        if ((_readVersions[room.id] ?? 0) !=
            (readVersionSnapshot[room.id] ?? 0)) {
          room.unreadCount = 0;
        }
      }
      _chats
        ..clear()
        ..addAll(remoteChats);
      notifyListeners();
    }
  }

  Future<bool> fetchChatRoom(String chatId) async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;
    final requestMutationVersion = _mutationVersion;
    final requestReadVersion = _readVersions[chatId] ?? 0;
    final remoteChat = await DatabaseApiService.instance.fetchChatById(
      chatId,
      viewerEmail: requestEmail,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return false;
    }
    if (remoteChat == null) return false;
    if (_mutationVersion != requestMutationVersion) return false;
    if ((_readVersions[chatId] ?? 0) != requestReadVersion) {
      remoteChat.unreadCount = 0;
    }
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx != -1) {
      _chats[idx] = remoteChat;
    } else {
      _chats.insert(0, remoteChat);
    }
    notifyListeners();
    return true;
  }

  ChatRoom? getChatById(String id) {
    try {
      return _chats.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  ChatRoom? findExistingChat({String? peerEmail, String? name}) {
    final cleanEmail = peerEmail?.trim().toLowerCase() ?? '';
    if (cleanEmail.isNotEmpty) {
      for (final chat in _chats) {
        if ((chat.peerEmail ?? '').trim().toLowerCase() == cleanEmail) {
          return chat;
        }
      }
    }

    final cleanName = name?.trim().toLowerCase() ?? '';
    if (cleanName.isNotEmpty &&
        !cleanName.startsWith('anonim #') &&
        cleanName != 'teman baru' &&
        cleanName != 'teman talkie') {
      for (final chat in _chats) {
        if (chat.name.trim().toLowerCase() == cleanName) {
          return chat;
        }
      }
    }

    return null;
  }

  String _buildAvatarText(String name) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return 'AN';
    final parts = trimmedName.split(' ');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (trimmedName.length >= 2) {
      return trimmedName.substring(0, 2).toUpperCase();
    }
    return trimmedName.toUpperCase();
  }

  String _buildPendingChatKey({required String name, String? recipientEmail}) {
    final email = recipientEmail?.trim().toLowerCase() ?? '';
    if (email.isNotEmpty) return 'email:$email';
    return 'name:${name.trim().toLowerCase()}';
  }

  void _upsertChat(ChatRoom room) {
    _chats.removeWhere((c) => c.id == room.id);
    _chats.insert(0, room);
    notifyListeners();
  }

  // Buat obrolan baru atau lanjutkan obrolan yang sudah ada dengan user yang sama
  Future<ChatRoomMutationResult> createOrOpenChat({
    required String name,
    required String tag,
    required String initialMessage,
    String? recipientEmail,
    String? recipientAvatarUrl,
    bool isAnonim = true,
    bool isTeman = false,
  }) async {
    final trimmedMessage = initialMessage.trim();
    if (trimmedMessage.isEmpty) {
      return ChatRoomMutationResult.failure(
        'Pesan pertama tidak boleh kosong.',
      );
    }
    final pendingKey = _buildPendingChatKey(
      name: name,
      recipientEmail: recipientEmail,
    );
    if (_pendingChatOpens.contains(pendingKey)) {
      return ChatRoomMutationResult.failure(
        'Permintaan obrolan sebelumnya masih diproses.',
      );
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingChatOpens.add(pendingKey);
    try {
      final existing = findExistingChat(peerEmail: recipientEmail, name: name);
      if (existing != null) {
        final sendResult = await sendMessage(existing.id, trimmedMessage);
        if (!_isSessionCurrent(requestEmail, requestUid) ||
            _requestGeneration != requestGeneration) {
          return ChatRoomMutationResult.failure(
            'Sesi login berubah. Silakan coba lagi.',
          );
        }
        if (!sendResult.success) {
          return ChatRoomMutationResult.failure(
            sendResult.errorMessage ?? 'Gagal mengirim pesan.',
          );
        }
        final latest = getChatById(existing.id) ?? existing;
        return ChatRoomMutationResult.success(latest, reused: true);
      }

      final now = DateTime.now();
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final id = 'chat_${now.millisecondsSinceEpoch}';
      final trimmedName = name.trim();
      final draftChat = ChatRoom(
        id: id,
        peerEmail: recipientEmail,
        name: trimmedName.isEmpty
            ? (isAnonim
                  ? 'Anonim #${now.millisecondsSinceEpoch % 1000}'
                  : 'Teman Talkie')
            : trimmedName,
        tag: tag.trim().isNotEmpty
            ? tag.trim()
            : (isAnonim ? 'Curhat' : 'Teman'),
        tagColor: isAnonim ? const Color(0xFF38BDF8) : const Color(0xFF10B981),
        avatarText: _buildAvatarText(trimmedName),
        avatarUrl: isAnonim ? null : recipientAvatarUrl,
        avatarColor: isAnonim
            ? const Color(0xFF1E3A8A)
            : const Color(0xFF0F766E),
        status: 'Aktif baru saja • Enkripsi Anonim',
        hasMegaphone: isAnonim,
        hasOnlineDot: true,
        isAnonim: isAnonim,
        isTeman: isTeman,
        unreadCount: 0,
        lastMessage: trimmedMessage,
        lastTime: timeStr,
        messages: const [],
      );

      final result = await DatabaseApiService.instance.createChat(
        draftChat,
        'msg_${now.microsecondsSinceEpoch}',
        trimmedMessage,
        recipientEmail: recipientEmail,
      );
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return ChatRoomMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success || result.room == null) {
        return ChatRoomMutationResult.failure(
          result.errorMessage ?? 'Gagal membuat obrolan.',
        );
      }

      _mutationVersion++;
      _upsertChat(result.room!);
      return ChatRoomMutationResult.success(
        result.room!,
        reused: result.reused,
      );
    } finally {
      _pendingChatOpens.remove(pendingKey);
    }
  }

  // Kirim pesan ke obrolan yang sedang aktif (server-confirmed)
  Future<ChatMessageMutationResult> sendMessage(
    String chatId,
    String text, {
    MessageType type = MessageType.text,
    String? mediaPath,
    String? fileName,
    String? fileSize,
    String? duration,
    String? previewText,
  }) async {
    final chat = getChatById(chatId);
    if (chat == null) {
      return ChatMessageMutationResult.failure('Obrolan tidak ditemukan.');
    }
    if (_pendingMessageSends.contains(chatId)) {
      return ChatMessageMutationResult.failure(
        'Pesan sebelumnya masih dikirim.',
      );
    }

    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final newMsg = ChatMessage(
      id: 'msg_${now.microsecondsSinceEpoch}',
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
      preview = text.trim().isNotEmpty ? text.trim() : '📷 Foto';
    } else if (type == MessageType.video) {
      preview = text.trim().isNotEmpty ? text.trim() : '🎥 Video';
    } else if (type == MessageType.audio) {
      preview =
          '🎵 Audio${duration != null && duration.trim().isNotEmpty ? ' (${duration.trim()})' : ''}';
    } else if (type == MessageType.file) {
      preview = '📄 Dokumen: ${fileName ?? "File"}';
    } else if (type == MessageType.sticker) {
      preview = 'Stiker';
    } else if (type == MessageType.poll) {
      preview = '📊 Poll';
    } else if (type == MessageType.event) {
      preview = '📅 Acara';
    }
    if (previewText != null && previewText.trim().isNotEmpty) {
      preview = previewText.trim();
    }
    final lastMessage = preview.isNotEmpty ? preview : 'Pesan baru';

    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingMessageSends.add(chatId);
    try {
      final result = await DatabaseApiService.instance.sendChatMessage(
        chatId,
        newMsg,
        lastMessage,
        senderEmail: requestEmail,
      );
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return ChatMessageMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latest = getChatById(chatId);
      if (latest != null) {
        final confirmedMsg = ChatMessage(
          id: result.messageId,
          isMe: newMsg.isMe,
          text: newMsg.text,
          time: newMsg.time,
          type: newMsg.type,
          mediaPath: newMsg.mediaPath,
          fileName: newMsg.fileName,
          fileSize: newMsg.fileSize,
          duration: newMsg.duration,
        );
        if (!latest.messages.any((m) => m.id == confirmedMsg.id)) {
          latest.messages.add(confirmedMsg);
        }
        latest.lastMessage = lastMessage;
        latest.lastTime = timeStr;
        final idx = _chats.indexWhere((c) => c.id == chatId);
        if (idx > 0) {
          _chats.removeAt(idx);
          _chats.insert(0, latest);
        }
        notifyListeners();
      }
      return result;
    } finally {
      _pendingMessageSends.remove(chatId);
    }
  }

  Future<ContentMutationResult> markAsRead(String chatId) async {
    final chat = getChatById(chatId);
    if (chat == null) {
      return ContentMutationResult.failure('Obrolan tidak ditemukan.');
    }
    if (_pendingReads.contains(chatId)) {
      return ContentMutationResult.failure(
        'Permintaan tandai dibaca sebelumnya masih diproses.',
      );
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingReads.add(chatId);
    try {
      final result = await DatabaseApiService.instance.markChatAsRead(chatId);
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return ContentMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _readVersions[chatId] = (_readVersions[chatId] ?? 0) + 1;
      final latest = getChatById(chatId);
      if (latest != null && latest.unreadCount > 0) {
        latest.unreadCount = 0;
        _chats.removeWhere((c) => c.id == chatId);
        _chats.insert(0, latest);
        notifyListeners();
      }
      return result;
    } finally {
      _pendingReads.remove(chatId);
    }
  }

  Future<PollVoteResult> voteOnPoll({
    required String chatId,
    required String messageId,
    required int optionIndex,
  }) async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    final result = await DatabaseApiService.instance.voteChatPoll(
      chatId: chatId,
      messageId: messageId,
      optionIndex: optionIndex,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return PollVoteResult.failure('Sesi login berubah. Silakan coba lagi.');
    }
    if (!result.success) return result;

    _mutationVersion++;
    final chat = getChatById(chatId);
    if (chat != null) {
      for (final message in chat.messages) {
        if (message.id == messageId) {
          message.pollVotes = Map<int, int>.from(result.votes);
          message.pollVote = result.myVote;
          break;
        }
      }
      notifyListeners();
    }
    return result;
  }

  Future<ChatRoomMutationResult> greetAndOpenChat({
    required String recipientEmail,
    String? message,
    bool sendGreeting = true,
  }) async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    final result = await DatabaseApiService.instance.greetUser(
      senderEmail: requestEmail,
      recipientEmail: recipientEmail,
      message: message,
      sendGreeting: sendGreeting,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return ChatRoomMutationResult.failure(
        'Sesi login berubah. Silakan coba lagi.',
      );
    }
    if (!result.success || result.room == null) return result;

    _mutationVersion++;
    _upsertChat(result.room!);
    return result;
  }
}
