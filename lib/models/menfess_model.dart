// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';

class MenfessComment {
  final String id;
  final String? userEmail;
  final String authorName;
  final String? avatarUrl;
  final String timeAgo;
  String text;
  int likesCount;
  bool isLiked;
  final String? avatarInitials;
  final IconData? avatarIcon;
  final Color avatarBgColor;
  final String? replyToUser;
  final String? imagePath;
  final List<MenfessComment> replies;
  final bool isOwner;

  MenfessComment({
    required this.id,
    this.userEmail,
    required this.authorName,
    this.avatarUrl,
    required this.timeAgo,
    required this.text,
    this.likesCount = 0,
    this.isLiked = false,
    this.avatarInitials,
    this.avatarIcon,
    this.avatarBgColor = const Color(0xFF1E3A8A),
    this.replyToUser,
    this.imagePath,
    List<MenfessComment>? replies,
    this.isOwner = false,
  }) : replies = replies ?? [];
}

class MenfessPost {
  final String id;
  final String? userEmail;
  final String authorName;
  final String authorHandle;
  final String? authorAvatarUrl;
  final String timeAgo;
  final String? targetTitle;
  final String content;
  final String tag;
  final String category;
  final String baseType;
  final bool isAnonymous;
  final bool allowComments;
  int likesCount;
  bool isLiked;
  int repliesCount;
  int repostCount;
  bool isReposted;
  String? repostPrivacy;
  bool isSaved;
  final bool isUserPost;
  final bool isOwner;
  final String? imagePath;
  final String? videoPath;
  final String? musicTitle;
  final String? likedByText;
  final String? hashtag;
  final List<MenfessComment> comments;

  MenfessPost({
    required this.id,
    this.userEmail,
    required this.authorName,
    required this.authorHandle,
    this.authorAvatarUrl,
    required this.timeAgo,
    this.targetTitle,
    required this.content,
    required this.tag,
    this.category = 'Curhat',
    this.baseType = 'Base Talkie (-Ikie!)',
    this.isAnonymous = true,
    this.allowComments = true,
    this.likesCount = 0,
    this.isLiked = false,
    this.repliesCount = 0,
    this.repostCount = 0,
    this.isReposted = false,
    this.repostPrivacy,
    this.isSaved = false,
    this.isUserPost = false,
    this.isOwner = false,
    this.imagePath,
    this.videoPath,
    this.musicTitle,
    this.likedByText,
    this.hashtag,
    List<MenfessComment>? comments,
  }) : comments = comments ?? [];

  String get formattedLikes {
    if (likesCount >= 1000000) {
      return '${(likesCount / 1000000).toStringAsFixed(1).replaceAll('.0', '')}M';
    } else if (likesCount >= 1000) {
      return '${(likesCount / 1000).toStringAsFixed(1).replaceAll('.0', '')}k';
    }
    return '$likesCount';
  }

  String get formattedReposts {
    if (repostCount >= 1000000) {
      return '${(repostCount / 1000000).toStringAsFixed(1).replaceAll('.0', '')}M';
    } else if (repostCount >= 1000) {
      return '${(repostCount / 1000).toStringAsFixed(1).replaceAll('.0', '')}k';
    }
    return '$repostCount';
  }
}
