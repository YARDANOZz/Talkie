// ignore_for_file: camel_case_types

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/user_session.dart';

class MenfessStore extends ChangeNotifier {
  static final MenfessStore _instance = MenfessStore._internal();
  static MenfessStore get instance => _instance;

  MenfessStore._internal();

  final List<MenfessPost> _posts = [];
  Timer? _syncTimer;
  int _requestGeneration = 0;
  int _mutationVersion = 0;
  final Set<String> _pendingPostLikes = {};
  final Set<String> _pendingPostSaves = {};
  final Set<String> _pendingReposts = {};
  final Set<String> _pendingCommentLikes = {};
  final Set<String> _pendingCommentSends = {};

  List<MenfessPost> get posts => List.unmodifiable(_posts);

  // Menfess created by current user (for "Menfess Saya" in profile)
  List<MenfessPost> get userPosts => _posts.where((p) => p.isUserPost).toList();

  // Posts reposted by user (for "Postingan Ulang" in profile)
  List<MenfessPost> get repostedPosts =>
      _posts.where((p) => p.isReposted).toList();

  // Posts where current user commented or replied (for "Balasan Saya" in profile)
  List<MenfessPost> get userRepliedPosts {
    final myName = UserSession.instance.displayName.toLowerCase();
    return _posts.where((p) {
      final hasComment = p.comments.any(
        (c) =>
            c.authorName.toLowerCase().contains(myName) ||
            c.authorName.contains('Kamu') ||
            c.replies.any(
              (r) =>
                  r.authorName.toLowerCase().contains(myName) ||
                  r.authorName.contains('Kamu'),
            ),
      );
      return hasComment;
    }).toList();
  }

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
    _posts.clear();
    _pendingPostLikes.clear();
    _pendingPostSaves.clear();
    _pendingReposts.clear();
    _pendingCommentLikes.clear();
    _pendingCommentSends.clear();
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
    final remotePosts = await DatabaseApiService.instance.fetchMenfess(
      viewerEmail: requestEmail,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return;
    }
    if (remotePosts != null) {
      if (_mutationVersion != requestMutationVersion) {
        return;
      }
      _posts
        ..clear()
        ..addAll(remotePosts);
      notifyListeners();
    }
  }

  Future<MenfessPost?> fetchSinglePost(String postId) async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;
    final requestMutationVersion = _mutationVersion;
    final remotePost = await DatabaseApiService.instance.fetchMenfessById(
      postId,
      viewerEmail: requestEmail,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return null;
    }
    if (remotePost == null) return _findPost(postId);
    if (_mutationVersion != requestMutationVersion) {
      return _findPost(postId);
    }
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx != -1) {
      _posts[idx] = remotePost;
    } else {
      _posts.insert(0, remotePost);
    }
    notifyListeners();
    return remotePost;
  }

  // Create & Publish new Menfess (server-confirmed)
  Future<PostCreateMutationResult> addPost({
    required String content,
    String? target,
    required String tag,
    String category = 'Curhat',
    required String baseType,
    required bool isAnonymous,
    required bool allowComments,
    String? imagePath,
    String? videoPath,
  }) async {
    final newId = 'menfess_${DateTime.now().millisecondsSinceEpoch}';
    final targetTitle = (target != null && target.trim().isNotEmpty)
        ? '[Ikie] ${target.trim()}'
        : null;
    final user = UserSession.instance;
    final requestEmail = user.email;
    final requestUid = user.firebaseUid;
    final requestGeneration = _requestGeneration;

    final newPost = MenfessPost(
      id: newId,
      userEmail: user.email,
      authorName: isAnonymous
          ? 'Dikirim secara Anonim'
          : '${user.displayName} (${user.handle})',
      authorHandle: 'Baru saja • [$baseType]',
      authorAvatarUrl: isAnonymous ? null : user.rawAvatarUrl,
      timeAgo: 'Baru saja',
      targetTitle: targetTitle,
      content: content.trim(),
      tag: tag.startsWith('#') ? tag : '#$tag',
      category: category,
      baseType: baseType,
      isAnonymous: isAnonymous,
      allowComments: allowComments,
      imagePath: imagePath,
      videoPath: videoPath,
      likesCount: 0,
      isLiked: false,
      repliesCount: 0,
      repostCount: 0,
      isReposted: false,
      isSaved: false,
      isUserPost: true,
      isOwner: true,
      comments: [],
    );

    final result = await DatabaseApiService.instance.createMenfess(
      newPost,
      userEmail: requestEmail,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return PostCreateMutationResult.failure(
        'Sesi login berubah saat mempublikasikan postingan. Silakan coba lagi.',
      );
    }
    if (!result.success) return result;

    _mutationVersion++;
    final serverPost = result.post ?? newPost;
    _posts.removeWhere((p) => p.id == serverPost.id);
    _posts.insert(0, serverPost);
    notifyListeners();
    return PostCreateMutationResult.success(serverPost);
  }

  // Ensure post exists in store
  MenfessPost? _findPost(String postId) {
    final index = _posts.indexWhere((p) => p.id == postId);
    return index != -1 ? _posts[index] : null;
  }

  // Toggle Like on any Post (server-confirmed)
  Future<PostLikeMutationResult> toggleLike(String postId) async {
    if (_findPost(postId) == null) {
      return PostLikeMutationResult.failure('Postingan tidak ditemukan.');
    }
    if (_pendingPostLikes.contains(postId)) {
      return PostLikeMutationResult.failure(
        'Permintaan suka sebelumnya masih diproses.',
      );
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingPostLikes.add(postId);
    try {
      final result =
          await DatabaseApiService.instance.togglePostLike(postId);
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return PostLikeMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latest = _findPost(postId);
      if (latest != null) {
        latest.isLiked = result.isLiked;
        latest.likesCount = result.likesCount;
        notifyListeners();
      }
      return result;
    } finally {
      _pendingPostLikes.remove(postId);
    }
  }

  Future<RepostMutationResult> repostPost(
    String postId, {
    String privacy = 'everyone',
  }) async {
    final post = _findPost(postId);
    if (post == null) {
      return RepostMutationResult.failure('Postingan tidak ditemukan.');
    }
    if (_pendingReposts.contains(postId)) {
      return RepostMutationResult.failure(
        'Permintaan repost sebelumnya masih diproses.',
      );
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingReposts.add(postId);
    try {
      final result = await DatabaseApiService.instance.repostPost(
        postId,
        privacy: privacy,
      );
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return RepostMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latest = _findPost(postId) ?? post;
      latest.isReposted = result.isReposted;
      latest.repostPrivacy = result.repostPrivacy ?? privacy;
      latest.repostCount = result.repostCount;
      notifyListeners();
      return result;
    } finally {
      _pendingReposts.remove(postId);
    }
  }

  Future<RepostMutationResult> unrepostPost(String postId) async {
    final post = _findPost(postId);
    if (post == null) {
      return RepostMutationResult.failure('Postingan tidak ditemukan.');
    }
    if (_pendingReposts.contains(postId)) {
      return RepostMutationResult.failure(
        'Permintaan repost sebelumnya masih diproses.',
      );
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingReposts.add(postId);
    try {
      final result = await DatabaseApiService.instance.unrepostPost(postId);
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return RepostMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latest = _findPost(postId) ?? post;
      latest.isReposted = result.isReposted;
      latest.repostPrivacy = result.repostPrivacy;
      latest.repostCount = result.repostCount;
      notifyListeners();
      return result;
    } finally {
      _pendingReposts.remove(postId);
    }
  }

  Future<RepostMutationResult> updateRepostPrivacy(
    String postId,
    String privacy,
  ) async {
    final post = _findPost(postId);
    if (post == null) {
      return RepostMutationResult.failure('Postingan tidak ditemukan.');
    }
    if (_pendingReposts.contains(postId)) {
      return RepostMutationResult.failure(
        'Permintaan repost sebelumnya masih diproses.',
      );
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingReposts.add(postId);
    try {
      final result = await DatabaseApiService.instance.updateRepostPrivacy(
        postId,
        privacy,
      );
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return RepostMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latest = _findPost(postId) ?? post;
      latest.isReposted = result.isReposted;
      latest.repostPrivacy = result.repostPrivacy ?? privacy;
      latest.repostCount = result.repostCount;
      notifyListeners();
      return result;
    } finally {
      _pendingReposts.remove(postId);
    }
  }

  Future<ContentMutationResult> deletePost(String postId) async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;
    final result = await DatabaseApiService.instance.deleteMenfess(postId);
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return ContentMutationResult.failure(
        'Sesi login berubah. Silakan coba lagi.',
      );
    }
    if (!result.success) return result;

    _mutationVersion++;
    _posts.removeWhere((p) => p.id == postId);
    notifyListeners();
    return result;
  }

  MenfessComment? _findCommentInList(
    List<MenfessComment> comments,
    String commentId,
  ) {
    for (final comment in comments) {
      if (comment.id == commentId) return comment;
      final nested = _findCommentInList(comment.replies, commentId);
      if (nested != null) return nested;
    }
    return null;
  }

  int _countCommentsInList(List<MenfessComment> comments) {
    var total = 0;
    for (final comment in comments) {
      total += 1 + _countCommentsInList(comment.replies);
    }
    return total;
  }

  Future<CommentMutationResult> updateComment(
    String postId,
    String commentId,
    String newText,
  ) async {
    final trimmed = newText.trim();
    if (trimmed.isEmpty) {
      return CommentMutationResult.failure('Komentar tidak boleh kosong.');
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;
    final result = await DatabaseApiService.instance.updateComment(
      commentId,
      trimmed,
    );
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return CommentMutationResult.failure(
        'Sesi login berubah. Silakan coba lagi.',
      );
    }
    if (!result.success) return result;

    _mutationVersion++;
    final latestPost = _findPost(postId);
    if (latestPost != null) {
      final comment = _findCommentInList(latestPost.comments, commentId);
      if (comment != null) {
        comment.text = result.comment?.text ?? trimmed;
      }
      notifyListeners();
    }
    return result;
  }

  Future<CommentMutationResult> deleteComment(
    String postId,
    String commentId,
  ) async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;
    final result = await DatabaseApiService.instance.deleteComment(commentId);
    if (!_isSessionCurrent(requestEmail, requestUid) ||
        _requestGeneration != requestGeneration) {
      return CommentMutationResult.failure(
        'Sesi login berubah. Silakan coba lagi.',
      );
    }
    if (!result.success) return result;

    _mutationVersion++;
    final latestPost = _findPost(postId);
    if (latestPost != null) {
      final removed = _removeCommentFromList(latestPost.comments, commentId);
      if (removed) {
        latestPost.repliesCount = result.repliesCount ??
            _countCommentsInList(latestPost.comments);
        notifyListeners();
      }
    }
    return result;
  }

  bool _removeCommentFromList(
    List<MenfessComment> comments,
    String commentId,
  ) {
    final directIndex = comments.indexWhere((c) => c.id == commentId);
    if (directIndex != -1) {
      comments.removeAt(directIndex);
      return true;
    }
    for (final comment in comments) {
      if (_removeCommentFromList(comment.replies, commentId)) {
        return true;
      }
    }
    return false;
  }

  // Toggle Bookmark/Save (server-confirmed)
  Future<PostSaveMutationResult> toggleSave(String postId) async {
    if (_findPost(postId) == null) {
      return PostSaveMutationResult.failure('Postingan tidak ditemukan.');
    }
    if (_pendingPostSaves.contains(postId)) {
      return PostSaveMutationResult.failure(
        'Permintaan simpan sebelumnya masih diproses.',
      );
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingPostSaves.add(postId);
    try {
      final result =
          await DatabaseApiService.instance.togglePostSave(postId);
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return PostSaveMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latest = _findPost(postId);
      if (latest != null) {
        latest.isSaved = result.isSaved;
        notifyListeners();
      }
      return result;
    } finally {
      _pendingPostSaves.remove(postId);
    }
  }

  // Check if liked
  bool isLiked(String postId) {
    final post = getPostById(postId);
    return post?.isLiked ?? false;
  }

  // Check if reposted
  bool isReposted(String postId) {
    final post = getPostById(postId);
    return post?.isReposted ?? false;
  }

  // Add Comment to Menfess (server-confirmed)
  Future<CommentMutationResult> addComment(
    String postId,
    String commentText, {
    String? imagePath,
  }) async {
    final trimmed = commentText.trim();
    final hasImage = imagePath != null && imagePath.isNotEmpty;
    if (trimmed.isEmpty && !hasImage) {
      return CommentMutationResult.failure('Komentar tidak boleh kosong.');
    }
    if (_findPost(postId) == null) {
      return CommentMutationResult.failure('Postingan tidak ditemukan.');
    }
    final pendingKey = 'comment:$postId';
    if (_pendingCommentSends.contains(pendingKey)) {
      return CommentMutationResult.failure(
        'Komentar sebelumnya masih dikirim.',
      );
    }

    final user = UserSession.instance;
    final requestEmail = user.email;
    final requestUid = user.firebaseUid;
    final requestGeneration = _requestGeneration;
    final newComment = MenfessComment(
      id: 'c_${DateTime.now().microsecondsSinceEpoch}',
      userEmail: user.email,
      authorName: user.displayName,
      avatarUrl: user.rawAvatarUrl,
      timeAgo: 'Baru saja',
      text: trimmed,
      likesCount: 0,
      isLiked: false,
      avatarInitials: user.avatarInitials,
      avatarBgColor: const Color(0xFF38BDF8),
      imagePath: imagePath,
      isOwner: true,
    );

    _pendingCommentSends.add(pendingKey);
    try {
      final result = await DatabaseApiService.instance.createComment(
        postId,
        newComment,
        userEmail: requestEmail,
      );
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return CommentMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final post = _findPost(postId);
      if (post != null) {
        post.comments.add(result.comment ?? newComment);
        post.repliesCount = result.repliesCount ?? (post.repliesCount + 1);
        notifyListeners();
      }
      return result;
    } finally {
      _pendingCommentSends.remove(pendingKey);
    }
  }

  // Toggle Like on Comment
  Future<CommentLikeMutationResult> toggleCommentLike(
    String postId,
    String commentId,
  ) async {
    final pendingKey = 'like:$commentId';
    if (_pendingCommentLikes.contains(pendingKey)) {
      return CommentLikeMutationResult.failure(
        'Permintaan suka komentar sebelumnya masih diproses.',
      );
    }
    final post = _findPost(postId);
    if (post == null) {
      return CommentLikeMutationResult.failure('Postingan tidak ditemukan.');
    }
    if (_findCommentInList(post.comments, commentId) == null) {
      return CommentLikeMutationResult.failure('Komentar tidak ditemukan.');
    }
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestGeneration = _requestGeneration;

    _pendingCommentLikes.add(pendingKey);
    try {
      final result =
          await DatabaseApiService.instance.toggleCommentLike(commentId);
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return CommentLikeMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latestPost = _findPost(postId);
      if (latestPost != null) {
        final latestComment =
            _findCommentInList(latestPost.comments, commentId);
        if (latestComment != null) {
          latestComment.isLiked = result.isLiked;
          latestComment.likesCount = result.likesCount;
          notifyListeners();
        }
      }
      return result;
    } finally {
      _pendingCommentLikes.remove(pendingKey);
    }
  }

  // Add nested reply to a comment (server-confirmed)
  Future<CommentMutationResult> addReply(
    String postId,
    String parentCommentId,
    String replyText, {
    String? replyToUser,
    String? imagePath,
  }) async {
    final trimmed = replyText.trim();
    final hasImage = imagePath != null && imagePath.isNotEmpty;
    if (trimmed.isEmpty && !hasImage) {
      return CommentMutationResult.failure('Balasan tidak boleh kosong.');
    }
    final post = _findPost(postId);
    if (post == null) {
      return CommentMutationResult.failure('Postingan tidak ditemukan.');
    }
    final parentComment = _findCommentInList(post.comments, parentCommentId);
    if (parentComment == null) {
      return CommentMutationResult.failure('Komentar tujuan tidak ditemukan.');
    }
    final pendingKey = 'reply:$postId:$parentCommentId';
    if (_pendingCommentSends.contains(pendingKey)) {
      return CommentMutationResult.failure(
        'Balasan sebelumnya masih dikirim.',
      );
    }

    final user = UserSession.instance;
    final requestEmail = user.email;
    final requestUid = user.firebaseUid;
    final requestGeneration = _requestGeneration;
    final newReply = MenfessComment(
      id: 'rep_${DateTime.now().microsecondsSinceEpoch}',
      userEmail: user.email,
      authorName: user.displayName,
      avatarUrl: user.rawAvatarUrl,
      timeAgo: 'Baru saja',
      text: trimmed,
      likesCount: 0,
      isLiked: false,
      avatarInitials: user.avatarInitials,
      avatarBgColor: const Color(0xFF38BDF8),
      replyToUser: replyToUser ?? parentComment.authorName,
      imagePath: imagePath,
      isOwner: true,
    );

    _pendingCommentSends.add(pendingKey);
    try {
      final result = await DatabaseApiService.instance.createComment(
        postId,
        newReply,
        parentId: parentCommentId,
        userEmail: requestEmail,
      );
      if (!_isSessionCurrent(requestEmail, requestUid) ||
          _requestGeneration != requestGeneration) {
        return CommentMutationResult.failure(
          'Sesi login berubah. Silakan coba lagi.',
        );
      }
      if (!result.success) return result;

      _mutationVersion++;
      final latestPost = _findPost(postId);
      if (latestPost != null) {
        final latestParent =
            _findCommentInList(latestPost.comments, parentCommentId);
        if (latestParent != null) {
          latestParent.replies.add(result.comment ?? newReply);
        }
        latestPost.repliesCount =
            result.repliesCount ?? (latestPost.repliesCount + 1);
        notifyListeners();
      }
      return result;
    } finally {
      _pendingCommentSends.remove(pendingKey);
    }
  }

  // Toggle Like on a nested Reply
  Future<CommentLikeMutationResult> toggleReplyLike(
    String postId,
    String parentCommentId,
    String replyId,
  ) {
    return toggleCommentLike(postId, replyId);
  }

  MenfessPost? getPostById(String postId) {
    try {
      return _posts.firstWhere((p) => p.id == postId);
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  void setPostsForTesting(List<MenfessPost> posts) {
    _posts
      ..clear()
      ..addAll(posts);
    notifyListeners();
  }
}
