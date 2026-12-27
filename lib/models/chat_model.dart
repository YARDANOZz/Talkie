// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';

enum MessageType { text, image, video, audio, file, sticker, poll, event }

enum MessageDeliveryStatus { sent, delivered, read }

class ChatMessage {
  final String id;
  final bool isMe;
  final String text;
  final String time;
  final MessageType type;
  final String? mediaPath;
  final String? fileName;
  final String? fileSize;
  final String? duration;
  final MessageDeliveryStatus deliveryStatus;
  Map<int, int> pollVotes;
  int? pollVote;

  ChatMessage({
    required this.id,
    required this.isMe,
    required this.text,
    required this.time,
    this.type = MessageType.text,
    this.mediaPath,
    this.fileName,
    this.fileSize,
    this.duration,
    this.deliveryStatus = MessageDeliveryStatus.sent,
    Map<int, int>? pollVotes,
    this.pollVote,
  }) : pollVotes = pollVotes ?? {};
}

class ChatRoom {
  final String id;
  final String? peerEmail;
  final String name;
  final String tag;
  final Color tagColor;
  final String avatarText;
  final String? avatarUrl;
  final Color avatarColor;
  final String status;
  final bool hasMegaphone;
  final bool hasOnlineDot;
  final bool isAnonim;
  final bool isTeman;
  int unreadCount;
  String lastMessage;
  String lastTime;
  final List<ChatMessage> messages;

  ChatRoom({
    required this.id,
    this.peerEmail,
    required this.name,
    required this.tag,
    this.tagColor = const Color(0xFF38BDF8),
    required this.avatarText,
    this.avatarUrl,
    this.avatarColor = const Color(0xFF1E3A8A),
    this.status = 'Aktif 5 menit lalu • Enkripsi Anonim',
    this.hasMegaphone = false,
    this.hasOnlineDot = true,
    this.isAnonim = true,
    this.isTeman = false,
    this.unreadCount = 0,
    required this.lastMessage,
    required this.lastTime,
    List<ChatMessage>? messages,
  }) : messages = messages ?? [];
}
