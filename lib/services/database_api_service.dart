// ignore_for_file: camel_case_types

import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/api_config.dart';
import 'package:talkie/services/user_session.dart';

class TalkieRemoteUser {
  final int id;
  final String email;
  final String? handle;
  final String? displayName;
  final String? bio;
  final String? avatarUrl;
  final String campusShortName;
  final String campusFullName;
  final String angkatan;
  final String roleLabel;
  final bool isFollowing;
  final bool isFollower;
  final bool isFriend;
  final String followStatus; // 'none', 'following', 'follow_back', 'friends'
  final int followersCount;
  final int followingCount;
  final int friendsCount;
  final int menfessCount;
  final int likesCount;

  const TalkieRemoteUser({
    required this.id,
    required this.email,
    this.handle,
    this.displayName,
    this.bio,
    this.avatarUrl,
    required this.campusShortName,
    this.campusFullName = '',
    this.angkatan = '25',
    required this.roleLabel,
    this.isFollowing = false,
    this.isFollower = false,
    this.isFriend = false,
    this.followStatus = 'none',
    this.followersCount = 0,
    this.followingCount = 0,
    this.friendsCount = 0,
    this.menfessCount = 0,
    this.likesCount = 0,
  });

  String get effectiveName {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim();
    }
    final local = email.split('@').first;
    final clean = local.replaceAll(RegExp(r'\.?\d+'), '').trim();
    return clean.isNotEmpty ? clean : local;
  }

  String get effectiveHandle {
    if (handle != null && handle!.trim().isNotEmpty) {
      final h = handle!.trim();
      return h.startsWith('@') ? h : '@$h';
    }
    return '@$effectiveName';
  }

  String get initials {
    final name = effectiveName.toUpperCase();
    if (name.length >= 2) return name.substring(0, 2);
    if (name.isNotEmpty) return name;
    return 'TK';
  }
}

class UserDetailResponse {
  final TalkieRemoteUser user;
  final List<MenfessPost> posts;
  final List<MenfessPost> repostedPosts;

  const UserDetailResponse({
    required this.user,
    required this.posts,
    this.repostedPosts = const [],
  });
}

class ContentMutationResult {
  final bool success;
  final String? errorMessage;

  const ContentMutationResult._({required this.success, this.errorMessage});

  factory ContentMutationResult.success() =>
      const ContentMutationResult._(success: true);

  factory ContentMutationResult.failure(String message) =>
      ContentMutationResult._(success: false, errorMessage: message);
}

class CommentMutationResult {
  final bool success;
  final String? errorMessage;
  final MenfessComment? comment;
  final int? repliesCount;

  const CommentMutationResult._({
    required this.success,
    this.errorMessage,
    this.comment,
    this.repliesCount,
  });

  factory CommentMutationResult.success({
    MenfessComment? comment,
    int? repliesCount,
  }) => CommentMutationResult._(
    success: true,
    comment: comment,
    repliesCount: repliesCount,
  );

  factory CommentMutationResult.failure(String message) =>
      CommentMutationResult._(success: false, errorMessage: message);
}

class RepostMutationResult {
  final bool success;
  final String? errorMessage;
  final bool isReposted;
  final String? repostPrivacy;
  final int repostCount;

  const RepostMutationResult._({
    required this.success,
    this.errorMessage,
    this.isReposted = false,
    this.repostPrivacy,
    this.repostCount = 0,
  });

  factory RepostMutationResult.success({
    required bool isReposted,
    String? repostPrivacy,
    required int repostCount,
  }) => RepostMutationResult._(
    success: true,
    isReposted: isReposted,
    repostPrivacy: repostPrivacy,
    repostCount: repostCount,
  );

  factory RepostMutationResult.failure(String message) =>
      RepostMutationResult._(success: false, errorMessage: message);
}

class PostLikeMutationResult {
  final bool success;
  final String? errorMessage;
  final int likesCount;
  final bool isLiked;

  const PostLikeMutationResult._({
    required this.success,
    this.errorMessage,
    this.likesCount = 0,
    this.isLiked = false,
  });

  factory PostLikeMutationResult.success({
    required int likesCount,
    required bool isLiked,
  }) => PostLikeMutationResult._(
    success: true,
    likesCount: likesCount,
    isLiked: isLiked,
  );

  factory PostLikeMutationResult.failure(String message) =>
      PostLikeMutationResult._(success: false, errorMessage: message);
}

class PostSaveMutationResult {
  final bool success;
  final String? errorMessage;
  final bool isSaved;

  const PostSaveMutationResult._({
    required this.success,
    this.errorMessage,
    this.isSaved = false,
  });

  factory PostSaveMutationResult.success({required bool isSaved}) =>
      PostSaveMutationResult._(success: true, isSaved: isSaved);

  factory PostSaveMutationResult.failure(String message) =>
      PostSaveMutationResult._(success: false, errorMessage: message);
}

class CommentLikeMutationResult {
  final bool success;
  final String? errorMessage;
  final int likesCount;
  final bool isLiked;

  const CommentLikeMutationResult._({
    required this.success,
    this.errorMessage,
    this.likesCount = 0,
    this.isLiked = false,
  });

  factory CommentLikeMutationResult.success({
    required int likesCount,
    required bool isLiked,
  }) => CommentLikeMutationResult._(
    success: true,
    likesCount: likesCount,
    isLiked: isLiked,
  );

  factory CommentLikeMutationResult.failure(String message) =>
      CommentLikeMutationResult._(success: false, errorMessage: message);
}

class PostCreateMutationResult {
  final bool success;
  final String? errorMessage;
  final MenfessPost? post;

  const PostCreateMutationResult._({
    required this.success,
    this.errorMessage,
    this.post,
  });

  factory PostCreateMutationResult.success(MenfessPost post) =>
      PostCreateMutationResult._(success: true, post: post);

  factory PostCreateMutationResult.failure(String message) =>
      PostCreateMutationResult._(success: false, errorMessage: message);
}

class ChatRoomMutationResult {
  final bool success;
  final String? errorMessage;
  final ChatRoom? room;
  final bool reused;

  const ChatRoomMutationResult._({
    required this.success,
    this.errorMessage,
    this.room,
    this.reused = false,
  });

  factory ChatRoomMutationResult.success(
    ChatRoom room, {
    bool reused = false,
  }) => ChatRoomMutationResult._(success: true, room: room, reused: reused);

  factory ChatRoomMutationResult.failure(String message) =>
      ChatRoomMutationResult._(success: false, errorMessage: message);
}

class ChatMessageMutationResult {
  final bool success;
  final String? errorMessage;
  final String messageId;

  const ChatMessageMutationResult._({
    required this.success,
    this.errorMessage,
    this.messageId = '',
  });

  factory ChatMessageMutationResult.success(String messageId) =>
      ChatMessageMutationResult._(success: true, messageId: messageId);

  factory ChatMessageMutationResult.failure(String message) =>
      ChatMessageMutationResult._(success: false, errorMessage: message);
}

class ChatMediaUploadResult {
  final bool success;
  final String? mediaUrl;
  final String? fileName;
  final String? fileSize;
  final String? errorMessage;

  const ChatMediaUploadResult._({
    required this.success,
    this.mediaUrl,
    this.fileName,
    this.fileSize,
    this.errorMessage,
  });

  factory ChatMediaUploadResult.success({
    required String mediaUrl,
    required String fileName,
    required String fileSize,
  }) => ChatMediaUploadResult._(
    success: true,
    mediaUrl: mediaUrl,
    fileName: fileName,
    fileSize: fileSize,
  );

  factory ChatMediaUploadResult.failure(String message) =>
      ChatMediaUploadResult._(success: false, errorMessage: message);
}

class FollowResult {
  final bool isFollowing;
  final bool isFollower;
  final bool isFriend;
  final String followStatus;
  final int followersCount;
  final int followingCount;
  final int friendsCount;

  const FollowResult({
    required this.isFollowing,
    required this.isFollower,
    required this.isFriend,
    required this.followStatus,
    required this.followersCount,
    required this.followingCount,
    required this.friendsCount,
  });
}

class MenfessImageUploadResult {
  final String? imageUrl;
  final String? errorMessage;

  const MenfessImageUploadResult._({this.imageUrl, this.errorMessage});

  factory MenfessImageUploadResult.success(String imageUrl) =>
      MenfessImageUploadResult._(imageUrl: imageUrl);

  factory MenfessImageUploadResult.failure(String message) =>
      MenfessImageUploadResult._(errorMessage: message);

  bool get isSuccess => imageUrl != null;
}

class MenfessVideoUploadResult {
  final String? videoUrl;
  final String? errorMessage;

  const MenfessVideoUploadResult._({this.videoUrl, this.errorMessage});

  factory MenfessVideoUploadResult.success(String videoUrl) =>
      MenfessVideoUploadResult._(videoUrl: videoUrl);

  factory MenfessVideoUploadResult.failure(String message) =>
      MenfessVideoUploadResult._(errorMessage: message);

  bool get isSuccess => videoUrl != null;
}

class PollVoteResult {
  final bool success;
  final Map<int, int> votes;
  final int? myVote;
  final String? errorMessage;

  const PollVoteResult._({
    required this.success,
    this.votes = const {},
    this.myVote,
    this.errorMessage,
  });

  factory PollVoteResult.success({
    required Map<int, int> votes,
    required int myVote,
  }) => PollVoteResult._(success: true, votes: votes, myVote: myVote);

  factory PollVoteResult.failure(String message) =>
      PollVoteResult._(success: false, errorMessage: message);
}

Map<int, int> _parsePollVotes(dynamic raw) {
  final result = <int, int>{};
  if (raw is Map) {
    raw.forEach((key, value) {
      final index = int.tryParse(key.toString());
      final count = value is num ? value.toInt() : int.tryParse('$value');
      if (index != null && index >= 0 && count != null && count >= 0) {
        result[index] = count;
      }
    });
  }
  return result;
}

class DatabaseApiService {
  DatabaseApiService._internal();
  static final DatabaseApiService instance = DatabaseApiService._internal();

  static const Duration _timeout = Duration(seconds: 6);

  Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    try {
      if (Firebase.apps.isNotEmpty) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final token = await user.getIdToken();
          if (token != null && token.isNotEmpty) {
            headers['Authorization'] = 'Bearer $token';
          }
        }
      }
    } catch (e) {
      debugPrint('Talkie DB getIdToken skipped: $e');
    }

    return headers;
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    if (queryParameters == null || queryParameters.isEmpty) return uri;
    return uri.replace(queryParameters: queryParameters);
  }

  String _httpStatusLabel(int statusCode) {
    switch (statusCode) {
      case 401:
        return 'Unauthorized: Firebase ID Token ditolak/tidak valid';
      case 404:
        return 'Not Found: user terautentikasi belum terdaftar atau belum terikat firebase_uid';
      case 409:
        return 'Conflict: email sudah terhubung dengan firebase_uid lain';
      case 422:
        return 'Unprocessable Entity: validasi payload ditolak';
      case 500:
        return 'Internal Server Error: kegagalan server/database';
      default:
        return 'status HTTP tidak dikenali';
    }
  }

  String? _activeFirebaseUid() {
    if (Firebase.apps.isEmpty) return null;
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  bool _isSessionCurrent(String? requestUid) {
    if (Firebase.apps.isEmpty) return true;
    return _activeFirebaseUid() == requestUid;
  }

  Future<bool> checkHealth() async {
    try {
      final res = await http
          .get(_uri('/health'), headers: await _headers())
          .timeout(_timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<TalkieRemoteUser>> fetchUsers({
    String? excludeEmail,
    String? search,
  }) async {
    try {
      final params = <String, String>{};
      if (excludeEmail != null && excludeEmail.isNotEmpty) {
        params['exclude_email'] = excludeEmail;
      }
      if (search != null && search.trim().isNotEmpty) {
        params['search'] = search.trim();
      }
      final res = await http
          .get(_uri('/users', params), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode != 200) return [];

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final List<dynamic> items = decoded['data'] as List<dynamic>? ?? [];
      return items
          .map((raw) => _parseRemoteUser(raw as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Talkie DB fetchUsers error: $e');
      return [];
    }
  }

  Future<UserDetailResponse?> fetchUserDetail(
    String targetEmail, {
    String? viewerEmail,
  }) async {
    try {
      final params = <String, String>{'email': targetEmail.trim()};
      final res = await http
          .get(_uri('/users/detail', params), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final userMap = decoded['user'] as Map<String, dynamic>?;
      if (userMap == null) return null;

      final rawPosts = decoded['posts'] as List<dynamic>? ?? [];
      final rawReposted = decoded['reposted_posts'] as List<dynamic>? ?? [];
      return UserDetailResponse(
        user: _parseRemoteUser(userMap),
        posts: rawPosts
            .map((item) => _parsePost(item as Map<String, dynamic>))
            .toList(),
        repostedPosts: rawReposted
            .map((item) => _parsePost(item as Map<String, dynamic>))
            .toList(),
      );
    } catch (e) {
      debugPrint('Talkie DB fetchUserDetail error: $e');
      return null;
    }
  }

  Future<FollowResult?> toggleFollow({
    required String followerEmail,
    required String targetEmail,
    String action = 'toggle',
  }) async {
    try {
      final res = await http
          .post(
            _uri('/users/follow'),
            headers: await _headers(),
            body: jsonEncode({'target_email': targetEmail, 'action': action}),
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final targetCounts =
          decoded['target_counts'] as Map<String, dynamic>? ?? {};
      final viewerCounts =
          decoded['viewer_counts'] as Map<String, dynamic>? ?? {};

      if (viewerCounts.isNotEmpty) {
        UserSession.instance.updateFollowCounts(
          followersCount: (viewerCounts['followers_count'] as num?)?.toInt(),
          followingCount: (viewerCounts['following_count'] as num?)?.toInt(),
          friendsCount: (viewerCounts['friends_count'] as num?)?.toInt(),
        );
      }

      return FollowResult(
        isFollowing: decoded['is_following'] as bool? ?? false,
        isFollower: decoded['is_follower'] as bool? ?? false,
        isFriend: decoded['is_friend'] as bool? ?? false,
        followStatus: decoded['follow_status'] as String? ?? 'none',
        followersCount: (targetCounts['followers_count'] as num?)?.toInt() ?? 0,
        followingCount: (targetCounts['following_count'] as num?)?.toInt() ?? 0,
        friendsCount: (targetCounts['friends_count'] as num?)?.toInt() ?? 0,
      );
    } catch (e) {
      debugPrint('Talkie DB toggleFollow error: $e');
      return null;
    }
  }

  Future<ChatRoomMutationResult> greetUser({
    required String senderEmail,
    required String recipientEmail,
    String? message,
    bool sendGreeting = true,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/users/greet'),
            headers: await _headers(),
            body: jsonEncode({
              'recipient_email': recipientEmail,
              'message': message,
              'send_greeting': sendGreeting,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          return ChatRoomMutationResult.success(_parseChatRoom(data));
        }
        return ChatRoomMutationResult.failure(
          'Server tidak mengembalikan data obrolan.',
        );
      }
      return ChatRoomMutationResult.failure(
        _responseError(res, 'Gagal membuka obrolan.'),
      );
    } catch (e) {
      debugPrint('Talkie DB greetUser error: $e');
      return ChatRoomMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<void> syncUser({
    required String email,
    String? firebaseUid,
    String? handle,
    String? displayName,
    String? bio,
    String? avatarUrl,
    required String campusShortName,
    required String campusFullName,
    required String angkatan,
    required String nimMasked,
    required String roleLabel,
  }) async {
    final requestUid = _activeFirebaseUid();
    try {
      final headers = await _headers();
      final res = await http
          .post(
            _uri('/users/sync'),
            headers: headers,
            body: jsonEncode({
              'email': email,
              'firebase_uid': firebaseUid,
              'handle': handle,
              'display_name': displayName,
              'bio': bio,
              'avatar_url': avatarUrl,
              'campus_short_name': campusShortName,
              'campus_full_name': campusFullName,
              'angkatan': angkatan,
              'nim_masked': nimMasked,
              'role_label': roleLabel,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final userMap = decoded['user'] as Map<String, dynamic>?;
        if (userMap != null && _isSessionCurrent(requestUid)) {
          UserSession.instance.applyRemoteUser(userMap);
        }
      } else {
        final authState = headers.containsKey('Authorization')
            ? 'Authorization ada'
            : 'Authorization tidak ada';
        debugPrint(
          'Talkie DB syncUser: GAGAL HTTP ${res.statusCode} - '
          '${_httpStatusLabel(res.statusCode)} ($authState).',
        );
      }
    } catch (e) {
      debugPrint('Talkie DB syncUser skipped: $e');
    }
  }

  Future<void> fetchUserProfile(String email) async {
    if (email.trim().isEmpty) return;
    final requestUid = _activeFirebaseUid();
    try {
      final res = await http
          .get(
            _uri('/users/profile', {'email': email.trim()}),
            headers: await _headers(),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final userMap = decoded['user'] as Map<String, dynamic>?;
        if (userMap != null && _isSessionCurrent(requestUid)) {
          UserSession.instance.applyRemoteUser(userMap);
        }
      }
    } catch (e) {
      debugPrint('Talkie DB fetchUserProfile skipped: $e');
    }
  }

  Future<String?> updateProfile({
    required String email,
    required String displayName,
    required String handle,
    required String bio,
  }) async {
    final requestUid = _activeFirebaseUid();
    try {
      final res = await http
          .post(
            _uri('/users/profile'),
            headers: await _headers(),
            body: jsonEncode({
              'email': email,
              'display_name': displayName,
              'handle': handle,
              'bio': bio,
              'campus_short_name': UserSession.instance.campusShortName,
              'campus_full_name': UserSession.instance.campusFullName,
              'angkatan': UserSession.instance.angkatan,
              'nim_masked': UserSession.instance.nimMasked,
              'role_label': UserSession.instance.roleLabel,
            }),
          )
          .timeout(_timeout);

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        final userMap = decoded['user'] as Map<String, dynamic>?;
        if (userMap != null && _isSessionCurrent(requestUid)) {
          UserSession.instance.applyRemoteUser(userMap);
        }
        return null;
      }
      return decoded['message'] as String? ??
          'Gagal menyimpan profil ke server.';
    } catch (e) {
      debugPrint('Talkie DB updateProfile error: $e');
      return 'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.';
    }
  }

  Future<String?> uploadAvatar({
    required String email,
    required Uint8List bytes,
    required String extension,
  }) async {
    final cleanExt = extension.trim().toLowerCase().replaceAll('.', '');
    const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
    if (bytes.isEmpty) {
      return 'File foto profil kosong. Pilih ulang foto.';
    }
    if (bytes.length > 5 * 1024 * 1024) {
      return 'Ukuran foto profil maksimal 5 MB.';
    }
    if (!allowedExtensions.contains(cleanExt)) {
      return 'Format foto profil harus JPEG, PNG, atau WebP.';
    }

    final requestUid = _activeFirebaseUid();
    try {
      final res = await http
          .post(
            _uri('/users/avatar'),
            headers: await _headers(),
            body: jsonEncode({
              'email': email,
              'avatar_base64': base64Encode(bytes),
              'extension': cleanExt == 'jpeg' ? 'jpg' : cleanExt,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        if (!_isSessionCurrent(requestUid)) {
          return 'Sesi login berubah saat mengunggah foto profil. Silakan coba lagi.';
        }
        final userMap = decoded['user'] as Map<String, dynamic>?;
        if (userMap != null) {
          UserSession.instance.applyRemoteUser(userMap);
        }
        UserSession.instance.setLocalAvatarBytes(bytes);
        return null;
      }
      return decoded['message'] as String? ?? 'Gagal mengunggah foto profil.';
    } catch (e) {
      debugPrint('Talkie DB uploadAvatar error: $e');
      return 'Gagal mengunggah foto profil ke server: $e';
    }
  }

  Future<List<MenfessPost>?> fetchMenfess({String? viewerEmail}) async {
    try {
      final res = await http
          .get(_uri('/menfess'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final List<dynamic> items = decoded['data'] as List<dynamic>? ?? [];
      return items
          .map((item) => _parsePost(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Talkie DB fetchMenfess error: $e');
      return null;
    }
  }

  Future<MenfessPost?> fetchMenfessById(
    String postId, {
    String? viewerEmail,
  }) async {
    try {
      final res = await http
          .get(_uri('/menfess/$postId'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>?;
      return data != null ? _parsePost(data) : null;
    } catch (e) {
      debugPrint('Talkie DB fetchMenfessById error: $e');
      return null;
    }
  }

  String _resolveMenfessImageFileName(String? fileName, String? imagePath) {
    var name = fileName?.trim() ?? '';
    if (name.isEmpty && imagePath != null) {
      final cleanPath = imagePath.trim().replaceAll('\\', '/');
      final base = cleanPath.split('/').last;
      if (base.isNotEmpty && !base.contains(':')) {
        name = base;
      }
    }
    if (name.isEmpty) {
      name = 'menfess_${DateTime.now().millisecondsSinceEpoch}.jpg';
    }
    const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
    final dot = name.lastIndexOf('.');
    final ext = dot != -1 ? name.substring(dot + 1).toLowerCase() : '';
    if (!allowedExtensions.contains(ext)) {
      final stem = dot != -1 ? name.substring(0, dot) : name;
      name = '$stem.jpg';
    }
    return name;
  }

  Future<MenfessImageUploadResult> uploadMenfessImage({
    String? imagePath,
    Uint8List? imageBytes,
    String? fileName,
  }) async {
    final requestUid = _activeFirebaseUid();
    if (Firebase.apps.isEmpty || requestUid == null) {
      return MenfessImageUploadResult.failure(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    final hasBytes = imageBytes != null && imageBytes.isNotEmpty;
    final cleanPath = imagePath?.trim() ?? '';
    if (!hasBytes && cleanPath.isEmpty) {
      return MenfessImageUploadResult.failure(
        'File gambar tidak ditemukan. Pilih ulang gambar.',
      );
    }
    if (hasBytes && imageBytes.length > 5 * 1024 * 1024) {
      return MenfessImageUploadResult.failure(
        'Ukuran gambar terlalu besar. Maksimal 5 MB.',
      );
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != requestUid) {
        return MenfessImageUploadResult.failure(
          'Sesi login tidak ditemukan. Silakan masuk kembali.',
        );
      }

      final token = await user.getIdToken();
      if (token == null || token.isEmpty) {
        return MenfessImageUploadResult.failure(
          'Gagal mendapatkan token autentikasi. Silakan masuk kembali.',
        );
      }

      final request = http.MultipartRequest('POST', _uri('/menfess/image'));
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      final resolvedFileName = _resolveMenfessImageFileName(
        fileName,
        hasBytes ? null : cleanPath,
      );
      if (hasBytes) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            imageBytes,
            filename: resolvedFileName,
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            cleanPath,
            filename: resolvedFileName,
          ),
        );
      }

      final streamedRes = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final res = await http.Response.fromStream(streamedRes);

      if (!_isSessionCurrent(requestUid)) {
        return MenfessImageUploadResult.failure(
          'Sesi login berubah saat mengunggah gambar. Silakan coba lagi.',
        );
      }

      Map<String, dynamic>? decoded;
      try {
        final parsed = jsonDecode(res.body);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {}

      if (res.statusCode == 200 || res.statusCode == 201) {
        final imageUrl = (decoded?['image_url'] as String?)?.trim();
        final uri = imageUrl != null ? Uri.tryParse(imageUrl) : null;
        if (imageUrl != null &&
            uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty) {
          return MenfessImageUploadResult.success(imageUrl);
        }
        return MenfessImageUploadResult.failure(
          'Server tidak mengembalikan URL gambar HTTPS yang valid.',
        );
      }

      if (res.statusCode == 401) {
        return MenfessImageUploadResult.failure(
          'Sesi login tidak valid. Silakan masuk kembali.',
        );
      }

      final serverMessage = (decoded?['message'] as String?)?.trim();
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return MenfessImageUploadResult.failure(serverMessage);
      }

      if (res.statusCode == 413) {
        return MenfessImageUploadResult.failure(
          'Ukuran gambar terlalu besar. Maksimal 5 MB.',
        );
      }
      if (res.statusCode == 422) {
        return MenfessImageUploadResult.failure(
          'Gambar ditolak server. Gunakan JPEG, PNG, atau WebP maksimal 5 MB.',
        );
      }

      return MenfessImageUploadResult.failure(
        'Gagal mengunggah gambar (HTTP ${res.statusCode}).',
      );
    } on TimeoutException {
      return MenfessImageUploadResult.failure(
        'Unggah gambar terlalu lama. Periksa koneksi lalu coba lagi.',
      );
    } catch (e) {
      debugPrint('Talkie DB uploadMenfessImage gagal: ${e.runtimeType}');
      return MenfessImageUploadResult.failure(
        'Gagal mengunggah gambar. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  String _resolveMenfessVideoFileName(String? fileName, String videoPath) {
    var name = fileName?.trim() ?? '';
    if (name.isEmpty) {
      final cleanPath = videoPath.trim().replaceAll('\\', '/');
      final base = cleanPath.split('/').last;
      if (base.isNotEmpty && !base.contains(':')) {
        name = base;
      }
    }
    if (name.isEmpty) {
      name = 'menfess_${DateTime.now().millisecondsSinceEpoch}.mp4';
    }
    const allowedExtensions = [
      'mp4',
      'mov',
      'webm',
      'mkv',
      'avi',
      'm4v',
      '3gp',
    ];
    final dot = name.lastIndexOf('.');
    final ext = dot != -1 ? name.substring(dot + 1).toLowerCase() : '';
    if (!allowedExtensions.contains(ext)) {
      final stem = dot != -1 ? name.substring(0, dot) : name;
      name = '$stem.mp4';
    }
    return name;
  }

  Future<MenfessVideoUploadResult> uploadMenfessVideo({
    required String videoPath,
    String? fileName,
  }) async {
    final cleanPath = videoPath.trim();
    if (cleanPath.isEmpty) {
      return MenfessVideoUploadResult.failure(
        'File video tidak ditemukan. Pilih ulang video.',
      );
    }
    final requestUid = _activeFirebaseUid();
    if (Firebase.apps.isEmpty || requestUid == null) {
      return MenfessVideoUploadResult.failure(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != requestUid) {
        return MenfessVideoUploadResult.failure(
          'Sesi login tidak ditemukan. Silakan masuk kembali.',
        );
      }

      final token = await user.getIdToken();
      if (token == null || token.isEmpty) {
        return MenfessVideoUploadResult.failure(
          'Gagal mendapatkan token autentikasi. Silakan masuk kembali.',
        );
      }

      final request = http.MultipartRequest('POST', _uri('/menfess/video'));
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      final resolvedFileName = _resolveMenfessVideoFileName(
        fileName,
        cleanPath,
      );
      request.files.add(
        await http.MultipartFile.fromPath(
          'video',
          cleanPath,
          filename: resolvedFileName,
        ),
      );

      final streamedRes = await request.send().timeout(
        const Duration(seconds: 120),
      );
      final res = await http.Response.fromStream(streamedRes);

      if (!_isSessionCurrent(requestUid)) {
        return MenfessVideoUploadResult.failure(
          'Sesi login berubah saat mengunggah video. Silakan coba lagi.',
        );
      }

      Map<String, dynamic>? decoded;
      try {
        final parsed = jsonDecode(res.body);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {}

      if (res.statusCode == 200 || res.statusCode == 201) {
        final videoUrl = (decoded?['video_url'] as String?)?.trim();
        final uri = videoUrl != null ? Uri.tryParse(videoUrl) : null;
        if (videoUrl != null &&
            uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty) {
          return MenfessVideoUploadResult.success(videoUrl);
        }
        return MenfessVideoUploadResult.failure(
          'Server tidak mengembalikan URL video HTTPS yang valid.',
        );
      }

      if (res.statusCode == 401) {
        return MenfessVideoUploadResult.failure(
          'Sesi login tidak valid. Silakan masuk kembali.',
        );
      }

      final serverMessage = (decoded?['message'] as String?)?.trim();
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return MenfessVideoUploadResult.failure(serverMessage);
      }

      if (res.statusCode == 413) {
        return MenfessVideoUploadResult.failure(
          'Ukuran video terlalu besar. Maksimal 50 MB.',
        );
      }
      if (res.statusCode == 422) {
        return MenfessVideoUploadResult.failure(
          'Video ditolak server. Gunakan format video maksimal 50 MB.',
        );
      }

      return MenfessVideoUploadResult.failure(
        'Gagal mengunggah video (HTTP ${res.statusCode}).',
      );
    } on TimeoutException {
      return MenfessVideoUploadResult.failure(
        'Unggah video terlalu lama. Periksa koneksi lalu coba lagi.',
      );
    } catch (e) {
      debugPrint('Talkie DB uploadMenfessVideo gagal: ${e.runtimeType}');
      return MenfessVideoUploadResult.failure(
        'Gagal mengunggah video. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<PostCreateMutationResult> createMenfess(
    MenfessPost post, {
    String? userEmail,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/menfess'),
            headers: await _headers(),
            body: jsonEncode({
              'id': post.id,
              'author_name': post.authorName,
              'author_handle': post.authorHandle,
              'time_ago': post.timeAgo,
              'target_title': post.targetTitle,
              'content': post.content,
              'tag': post.tag,
              'category': post.category,
              'base_type': post.baseType,
              'is_anonymous': post.isAnonymous,
              'allow_comments': post.allowComments,
              'is_user_post': post.isUserPost,
              'image_path': post.imagePath,
              'video_path': post.videoPath,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          return PostCreateMutationResult.success(_parsePost(data));
        }
        return PostCreateMutationResult.failure(
          'Server tidak mengembalikan data postingan.',
        );
      }
      return PostCreateMutationResult.failure(
        _responseError(res, 'Gagal mempublikasikan postingan.'),
      );
    } catch (e) {
      debugPrint('Talkie DB createMenfess error: $e');
      return PostCreateMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<PostLikeMutationResult> togglePostLike(String postId) async {
    try {
      final res = await http
          .post(
            _uri('/menfess/$postId/like'),
            headers: await _headers(),
            body: jsonEncode(<String, dynamic>{}),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return PostLikeMutationResult.success(
          likesCount: (decoded['likes_count'] as num?)?.toInt() ?? 0,
          isLiked: decoded['is_liked'] == true,
        );
      }
      return PostLikeMutationResult.failure(
        _responseError(res, 'Gagal memperbarui suka.'),
      );
    } catch (e) {
      debugPrint('Talkie DB togglePostLike error: $e');
      return PostLikeMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<PostSaveMutationResult> togglePostSave(String postId) async {
    try {
      final res = await http
          .post(
            _uri('/menfess/$postId/save'),
            headers: await _headers(),
            body: jsonEncode(<String, dynamic>{}),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return PostSaveMutationResult.success(
          isSaved: decoded['is_saved'] == true,
        );
      }
      return PostSaveMutationResult.failure(
        _responseError(res, 'Gagal memperbarui simpanan.'),
      );
    } catch (e) {
      debugPrint('Talkie DB togglePostSave error: $e');
      return PostSaveMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<CommentMutationResult> createComment(
    String postId,
    MenfessComment comment, {
    String? parentId,
    String? userEmail,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/menfess/$postId/comments'),
            headers: await _headers(),
            body: jsonEncode({
              'id': comment.id,
              'parent_id': parentId,
              'author_name': comment.authorName,
              'time_ago': comment.timeAgo,
              'text': comment.text,
              'avatar_initials': comment.avatarInitials,
              'avatar_bg_color': _colorToHex(comment.avatarBgColor),
              'reply_to_user': comment.replyToUser,
              'image_path': comment.imagePath,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        return CommentMutationResult.success(
          comment: data != null ? _parseComment(data) : null,
          repliesCount: (decoded['replies_count'] as num?)?.toInt(),
        );
      }
      return CommentMutationResult.failure(
        _responseError(res, 'Gagal mengirim komentar.'),
      );
    } catch (e) {
      debugPrint('Talkie DB createComment error: $e');
      return CommentMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<CommentLikeMutationResult> toggleCommentLike(String commentId) async {
    try {
      final res = await http
          .post(
            _uri('/comments/$commentId/like'),
            headers: await _headers(),
            body: jsonEncode(<String, dynamic>{}),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return CommentLikeMutationResult.success(
          likesCount: (decoded['likes_count'] as num?)?.toInt() ?? 0,
          isLiked: decoded['is_liked'] == true,
        );
      }
      return CommentLikeMutationResult.failure(
        _responseError(res, 'Gagal memperbarui suka komentar.'),
      );
    } catch (e) {
      debugPrint('Talkie DB toggleCommentLike error: $e');
      return CommentLikeMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  String _responseError(http.Response res, String fallback) {
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        final message = (decoded['message'] as String).trim();
        if (message.isNotEmpty) return message;
      }
    } catch (_) {}
    return fallback;
  }

  Future<ContentMutationResult> deleteMenfess(String postId) async {
    try {
      final res = await http
          .delete(_uri('/menfess/$postId'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        return ContentMutationResult.success();
      }
      return ContentMutationResult.failure(
        _responseError(res, 'Gagal menghapus postingan.'),
      );
    } catch (e) {
      debugPrint('Talkie DB deleteMenfess error: $e');
      return ContentMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<CommentMutationResult> updateComment(
    String commentId,
    String text,
  ) async {
    try {
      final res = await http
          .patch(
            _uri('/comments/$commentId'),
            headers: await _headers(),
            body: jsonEncode({'text': text}),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        return CommentMutationResult.success(
          comment: data != null ? _parseComment(data) : null,
        );
      }
      return CommentMutationResult.failure(
        _responseError(res, 'Gagal menyimpan komentar.'),
      );
    } catch (e) {
      debugPrint('Talkie DB updateComment error: $e');
      return CommentMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<CommentMutationResult> deleteComment(String commentId) async {
    try {
      final res = await http
          .delete(_uri('/comments/$commentId'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return CommentMutationResult.success(
          repliesCount: (decoded['replies_count'] as num?)?.toInt(),
        );
      }
      return CommentMutationResult.failure(
        _responseError(res, 'Gagal menghapus komentar.'),
      );
    } catch (e) {
      debugPrint('Talkie DB deleteComment error: $e');
      return CommentMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<RepostMutationResult> _submitRepost(
    String postId, {
    required String method,
    required Map<String, dynamic> body,
  }) async {
    final uri = _uri('/menfess/$postId/repost');
    try {
      final headers = await _headers();
      final res = method == 'PATCH'
          ? await http
                .patch(uri, headers: headers, body: jsonEncode(body))
                .timeout(_timeout)
          : await http
                .post(uri, headers: headers, body: jsonEncode(body))
                .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return RepostMutationResult.success(
          isReposted: decoded['is_reposted'] == true,
          repostPrivacy: decoded['repost_privacy'] as String?,
          repostCount: (decoded['repost_count'] as num?)?.toInt() ?? 0,
        );
      }
      return RepostMutationResult.failure(
        _responseError(res, 'Gagal memperbarui repost.'),
      );
    } catch (e) {
      debugPrint('Talkie DB repost request error: $e');
      return RepostMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<RepostMutationResult> repostPost(
    String postId, {
    String privacy = 'everyone',
  }) => _submitRepost(
    postId,
    method: 'POST',
    body: {'action': 'repost', 'privacy': privacy},
  );

  Future<RepostMutationResult> unrepostPost(String postId) =>
      _submitRepost(postId, method: 'POST', body: {'action': 'unrepost'});

  Future<RepostMutationResult> updateRepostPrivacy(
    String postId,
    String privacy,
  ) => _submitRepost(postId, method: 'PATCH', body: {'privacy': privacy});

  Future<List<ChatRoom>?> fetchChats({String? viewerEmail}) async {
    try {
      final res = await http
          .get(_uri('/chats'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final List<dynamic> items = decoded['data'] as List<dynamic>? ?? [];
      return items
          .map((item) => _parseChatRoom(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Talkie DB fetchChats error: $e');
      return null;
    }
  }

  Future<ChatRoom?> fetchChatById(String chatId, {String? viewerEmail}) async {
    try {
      final res = await http
          .get(_uri('/chats/$chatId'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>?;
      return data != null ? _parseChatRoom(data) : null;
    } catch (e) {
      debugPrint('Talkie DB fetchChatById error: $e');
      return null;
    }
  }

  Future<ChatRoomMutationResult> createChat(
    ChatRoom room,
    String initialMessageId,
    String initialMessage, {
    String? creatorEmail,
    String? recipientEmail,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/chats'),
            headers: await _headers(),
            body: jsonEncode({
              'id': room.id,
              'recipient_email': recipientEmail,
              'name': room.name,
              'tag': room.tag,
              'tag_color': _colorToHex(room.tagColor),
              'avatar_text': room.avatarText,
              'avatar_color': _colorToHex(room.avatarColor),
              'status': room.status,
              'has_megaphone': room.hasMegaphone,
              'has_online_dot': room.hasOnlineDot,
              'is_anonim': room.isAnonim,
              'is_teman': room.isTeman,
              'initial_message': initialMessage,
              'initial_message_id': initialMessageId,
              'last_time': room.lastTime,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          return ChatRoomMutationResult.success(
            _parseChatRoom(data),
            reused: decoded['status'] == 'reused',
          );
        }
        return ChatRoomMutationResult.failure(
          'Server tidak mengembalikan data obrolan.',
        );
      }
      return ChatRoomMutationResult.failure(
        _responseError(res, 'Gagal membuat obrolan.'),
      );
    } catch (e) {
      debugPrint('Talkie DB createChat error: $e');
      return ChatRoomMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<ChatMessageMutationResult> sendChatMessage(
    String chatId,
    ChatMessage message,
    String lastMessage, {
    String? senderEmail,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/chats/$chatId/messages'),
            headers: await _headers(),
            body: jsonEncode({
              'id': message.id,
              'text': message.text,
              'time': message.time,
              'type': message.type.name,
              'media_path': message.mediaPath,
              'file_name': message.fileName,
              'file_size': message.fileSize,
              'duration': message.duration,
              'last_message': lastMessage,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final id = (decoded['id'] as String?)?.trim();
        return ChatMessageMutationResult.success(
          id != null && id.isNotEmpty ? id : message.id,
        );
      }
      return ChatMessageMutationResult.failure(
        _responseError(res, 'Gagal mengirim pesan.'),
      );
    } catch (e) {
      debugPrint('Talkie DB sendChatMessage error: $e');
      return ChatMessageMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<ChatMediaUploadResult> uploadChatMedia({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (bytes.isEmpty) {
      return ChatMediaUploadResult.failure('File tidak ditemukan.');
    }
    if (bytes.length > 20 * 1024 * 1024) {
      return ChatMediaUploadResult.failure('Ukuran file maksimal 20 MB.');
    }

    final requestUid = _activeFirebaseUid();
    if (Firebase.apps.isEmpty || requestUid == null) {
      return ChatMediaUploadResult.failure(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != requestUid) {
        return ChatMediaUploadResult.failure(
          'Sesi login tidak ditemukan. Silakan masuk kembali.',
        );
      }

      final token = await user.getIdToken();
      if (token == null || token.isEmpty) {
        return ChatMediaUploadResult.failure(
          'Gagal mendapatkan token autentikasi. Silakan masuk kembali.',
        );
      }

      final request = http.MultipartRequest('POST', _uri('/chats/media'));
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );

      final streamedRes = await request.send().timeout(
        const Duration(seconds: 45),
      );
      final res = await http.Response.fromStream(streamedRes);

      if (!_isSessionCurrent(requestUid)) {
        return ChatMediaUploadResult.failure(
          'Sesi login berubah saat mengunggah media. Silakan coba lagi.',
        );
      }

      Map<String, dynamic>? decoded;
      try {
        final parsed = jsonDecode(res.body);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {}

      if (res.statusCode == 200 || res.statusCode == 201) {
        final mediaUrl = (decoded?['media_url'] as String?)?.trim();
        final uri = mediaUrl != null ? Uri.tryParse(mediaUrl) : null;
        if (mediaUrl != null &&
            uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty) {
          return ChatMediaUploadResult.success(
            mediaUrl: mediaUrl,
            fileName:
                (decoded?['file_name'] as String?)?.trim().isNotEmpty == true
                ? (decoded!['file_name'] as String).trim()
                : fileName,
            fileSize: (decoded?['file_size'] as String?)?.trim() ?? '',
          );
        }
        return ChatMediaUploadResult.failure(
          'Server tidak mengembalikan URL media yang valid.',
        );
      }

      final serverMessage = (decoded?['message'] as String?)?.trim();
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return ChatMediaUploadResult.failure(serverMessage);
      }
      if (res.statusCode == 413) {
        return ChatMediaUploadResult.failure(
          'Ukuran file terlalu besar. Maksimal 20 MB.',
        );
      }
      if (res.statusCode == 422) {
        return ChatMediaUploadResult.failure(
          'File ditolak server. Periksa format dan ukuran file.',
        );
      }
      return ChatMediaUploadResult.failure(
        'Gagal mengunggah media (HTTP ${res.statusCode}).',
      );
    } on TimeoutException {
      return ChatMediaUploadResult.failure(
        'Unggah media terlalu lama. Periksa koneksi lalu coba lagi.',
      );
    } catch (e) {
      debugPrint('Talkie DB uploadChatMedia error: ${e.runtimeType}');
      return ChatMediaUploadResult.failure(
        'Gagal mengunggah media. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<PollVoteResult> voteChatPoll({
    required String chatId,
    required String messageId,
    required int optionIndex,
  }) async {
    try {
      final res = await http
          .post(
            _uri(
              '/chats/$chatId/messages/${Uri.encodeComponent(messageId)}/poll-vote',
            ),
            headers: await _headers(),
            body: jsonEncode({'option_index': optionIndex}),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          return PollVoteResult.success(
            votes: _parsePollVotes(data['poll_votes']),
            myVote: (data['poll_my_vote'] as num?)?.toInt() ?? optionIndex,
          );
        }
        return PollVoteResult.failure(
          'Server tidak mengembalikan hasil polling.',
        );
      }
      return PollVoteResult.failure(
        _responseError(res, 'Gagal menyimpan pilihan polling.'),
      );
    } catch (e) {
      debugPrint('Talkie DB voteChatPoll error: $e');
      return PollVoteResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<ContentMutationResult> markChatAsRead(String chatId) async {
    try {
      final res = await http
          .post(_uri('/chats/$chatId/read'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        return ContentMutationResult.success();
      }
      return ContentMutationResult.failure(
        _responseError(res, 'Gagal menandai chat sudah dibaca.'),
      );
    } catch (e) {
      debugPrint('Talkie DB markChatAsRead error: $e');
      return ContentMutationResult.failure(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<bool> registerFcmToken({
    required String fcmToken,
    required String platform,
  }) async {
    if (fcmToken.trim().isEmpty) {
      debugPrint('Talkie DB registerFcmToken: dibatalkan, token FCM kosong.');
      return false;
    }
    try {
      final headers = await _headers();
      final authState = headers.containsKey('Authorization')
          ? 'Authorization ada'
          : 'Authorization tidak ada';
      debugPrint(
        'Talkie DB registerFcmToken: mengirim POST /users/fcm-token '
        '(platform: $platform, $authState).',
      );
      final res = await http
          .post(
            _uri('/users/fcm-token'),
            headers: headers,
            body: jsonEncode({
              'fcm_token': fcmToken.trim(),
              'platform': platform,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        debugPrint(
          'Talkie DB registerFcmToken: HTTP 200 berhasil (platform: $platform).',
        );
        return true;
      }
      debugPrint(
        'Talkie DB registerFcmToken: GAGAL HTTP ${res.statusCode} - '
        '${_httpStatusLabel(res.statusCode)} '
        '(platform: $platform, $authState).',
      );
      return false;
    } catch (e) {
      debugPrint(
        'Talkie DB registerFcmToken: gagal dengan exception '
        '${e.runtimeType} - $e',
      );
      return false;
    }
  }

  Future<bool> unregisterFcmToken() async {
    try {
      final res = await http
          .delete(_uri('/users/fcm-token'), headers: await _headers())
          .timeout(_timeout);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('Talkie DB unregisterFcmToken skipped: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchNotifications() async {
    try {
      final res = await http
          .get(_uri('/notifications'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Talkie DB fetchNotifications error: $e');
      return null;
    }
  }

  Future<void> markNotificationRead(int id) async {
    try {
      await http
          .post(_uri('/notifications/$id/read'), headers: await _headers())
          .timeout(_timeout);
    } catch (e) {
      debugPrint('Talkie DB markNotificationRead skipped: $e');
    }
  }

  Future<void> markAllNotificationsRead() async {
    try {
      await http
          .post(_uri('/notifications/read-all'), headers: await _headers())
          .timeout(_timeout);
    } catch (e) {
      debugPrint('Talkie DB markAllNotificationsRead skipped: $e');
    }
  }

  TalkieRemoteUser _parseRemoteUser(Map<String, dynamic> m) {
    return TalkieRemoteUser(
      id: (m['id'] as num?)?.toInt() ?? 0,
      email: m['email'] as String? ?? '',
      handle: m['handle'] as String?,
      displayName: m['display_name'] as String?,
      bio: m['bio'] as String?,
      avatarUrl: m['avatar_url'] as String?,
      campusShortName: m['campus_short_name'] as String? ?? 'Kampus',
      campusFullName: m['campus_full_name'] as String? ?? '',
      angkatan: m['angkatan'] as String? ?? '25',
      roleLabel: m['role_label'] as String? ?? '',
      isFollowing: m['is_following'] as bool? ?? false,
      isFollower: m['is_follower'] as bool? ?? false,
      isFriend: m['is_friend'] as bool? ?? false,
      followStatus: m['follow_status'] as String? ?? 'none',
      followersCount: (m['followers_count'] as num?)?.toInt() ?? 0,
      followingCount: (m['following_count'] as num?)?.toInt() ?? 0,
      friendsCount: (m['friends_count'] as num?)?.toInt() ?? 0,
      menfessCount: (m['menfess_count'] as num?)?.toInt() ?? 0,
      likesCount: (m['likes_count'] as num?)?.toInt() ?? 0,
    );
  }

  MenfessPost _parsePost(Map<String, dynamic> map) {
    final rawComments = map['comments'] as List<dynamic>? ?? [];
    return MenfessPost(
      id: map['id'] as String,
      userEmail: map['user_email'] as String?,
      authorName: map['author_name'] as String? ?? 'Dikirim secara Anonim',
      authorHandle: map['author_handle'] as String? ?? '@talkie_user',
      authorAvatarUrl: map['author_avatar_url'] as String?,
      timeAgo: map['time_ago'] as String? ?? 'Baru saja',
      targetTitle: map['target_title'] as String?,
      content: map['content'] as String? ?? '',
      tag: map['tag'] as String? ?? '#Curhat',
      category: map['category'] as String? ?? 'Curhat',
      baseType: map['base_type'] as String? ?? 'Base Talkie (-Ikie!)',
      isAnonymous: map['is_anonymous'] as bool? ?? true,
      allowComments: map['allow_comments'] as bool? ?? true,
      likesCount: (map['likes_count'] as num?)?.toInt() ?? 0,
      isLiked: map['is_liked'] as bool? ?? false,
      repliesCount: (map['replies_count'] as num?)?.toInt() ?? 0,
      repostCount: (map['repost_count'] as num?)?.toInt() ?? 0,
      isReposted: map['is_reposted'] as bool? ?? false,
      repostPrivacy: map['repost_privacy'] as String?,
      isSaved: map['is_saved'] as bool? ?? false,
      isUserPost: map['is_user_post'] as bool? ?? false,
      isOwner:
          map['is_owner'] as bool? ?? (map['is_user_post'] as bool? ?? false),
      imagePath: map['image_path'] as String?,
      videoPath: map['video_path'] as String?,
      musicTitle: map['music_title'] as String?,
      likedByText: map['liked_by_text'] as String?,
      hashtag: map['hashtag'] as String?,
      comments: rawComments
          .map((c) => _parseComment(c as Map<String, dynamic>))
          .toList(),
    );
  }

  MenfessComment _parseComment(Map<String, dynamic> map) {
    final rawReplies = map['replies'] as List<dynamic>? ?? [];
    return MenfessComment(
      id: map['id'] as String,
      userEmail: map['user_email'] as String?,
      authorName: map['author_name'] as String? ?? 'Anonim',
      avatarUrl: map['avatar_url'] as String?,
      timeAgo: map['time_ago'] as String? ?? 'Baru saja',
      text: map['text'] as String? ?? '',
      likesCount: (map['likes_count'] as num?)?.toInt() ?? 0,
      isLiked: map['is_liked'] as bool? ?? false,
      avatarInitials: map['avatar_initials'] as String?,
      avatarBgColor: _hexToColor(
        map['avatar_bg_color'] as String?,
        const Color(0xFF38BDF8),
      ),
      replyToUser: map['reply_to_user'] as String?,
      imagePath: map['image_path'] as String?,
      isOwner: map['is_owner'] as bool? ?? false,
      replies: rawReplies
          .map((r) => _parseComment(r as Map<String, dynamic>))
          .toList(),
    );
  }

  ChatRoom _parseChatRoom(Map<String, dynamic> map) {
    final rawMessages = map['messages'] as List<dynamic>? ?? [];
    return ChatRoom(
      id: map['id'] as String,
      peerEmail: map['peer_email'] as String?,
      name: map['name'] as String? ?? 'Anonim',
      tag: map['tag'] as String? ?? 'Curhat',
      tagColor: _hexToColor(
        map['tag_color'] as String?,
        const Color(0xFF38BDF8),
      ),
      avatarText: map['avatar_text'] as String? ?? 'AN',
      avatarUrl: map['avatar_url'] as String?,
      avatarColor: _hexToColor(
        map['avatar_color'] as String?,
        const Color(0xFF1E3A8A),
      ),
      status: map['status'] as String? ?? 'Aktif • Enkripsi Anonim',
      hasMegaphone: map['has_megaphone'] as bool? ?? false,
      hasOnlineDot: map['has_online_dot'] as bool? ?? true,
      isAnonim: map['is_anonim'] as bool? ?? true,
      isTeman: map['is_teman'] as bool? ?? false,
      unreadCount: (map['unread_count'] as num?)?.toInt() ?? 0,
      lastMessage: map['last_message'] as String? ?? '',
      lastTime: map['last_time'] as String? ?? '',
      messages: rawMessages.map((m) {
        final msg = m as Map<String, dynamic>;
        final typeStr = msg['type'] as String? ?? 'text';
        final msgType = MessageType.values.firstWhere(
          (e) => e.name == typeStr,
          orElse: () => MessageType.text,
        );
        final statusStr = msg['delivery_status'] as String? ?? 'sent';
        final deliveryStatus = MessageDeliveryStatus.values.firstWhere(
          (e) => e.name == statusStr,
          orElse: () => MessageDeliveryStatus.sent,
        );
        return ChatMessage(
          id: msg['id'] as String,
          isMe: msg['is_me'] as bool? ?? false,
          text: msg['text'] as String? ?? '',
          time: msg['time'] as String? ?? '',
          type: msgType,
          mediaPath: msg['media_path'] as String?,
          fileName: msg['file_name'] as String?,
          fileSize: msg['file_size'] as String?,
          duration: msg['duration'] as String?,
          deliveryStatus: deliveryStatus,
          pollVotes: _parsePollVotes(msg['poll_votes']),
          pollVote: msg['poll_my_vote'] is num
              ? (msg['poll_my_vote'] as num).toInt()
              : null,
        );
      }).toList(),
    );
  }

  Color _hexToColor(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      return Color(int.parse('FF$clean', radix: 16));
    }
    if (clean.length == 8) {
      return Color(int.parse(clean, radix: 16));
    }
    return fallback;
  }

  String _colorToHex(Color color) {
    final argb = color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .toUpperCase();
    return '#${argb.substring(2)}';
  }
}
