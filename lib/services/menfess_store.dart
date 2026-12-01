// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:talkie/models/menfess_model.dart';

class MenfessStore extends ChangeNotifier {
  static final MenfessStore _instance = MenfessStore._internal();
  static MenfessStore get instance => _instance;

  MenfessStore._internal() {
    _initSeedData();
  }

  final List<MenfessPost> _posts = [];

  List<MenfessPost> get posts => List.unmodifiable(_posts);

  // Menfess created by user (for "Menfess Saya" in profile)
  List<MenfessPost> get userPosts => _posts.where((p) => p.isUserPost).toList();

  // Posts reposted by user (for "Postingan Ulang" in profile)
  List<MenfessPost> get repostedPosts =>
      _posts.where((p) => p.isReposted).toList();

  // Posts where user commented or replied (for "Balasan Saya" in profile)
  List<MenfessPost> get userRepliedPosts {
    return _posts.where((p) {
      final hasComment = p.comments.any(
        (c) =>
            c.authorName.contains('mindcast') ||
            c.authorName.contains('Kamu') ||
            c.replies.any(
              (r) =>
                  r.authorName.contains('mindcast') ||
                  r.authorName.contains('Kamu'),
            ),
      );
      return hasComment;
    }).toList();
  }

  void _initSeedData() {
    _posts.add(
      MenfessPost(
        id: 'menfess_seed_1',
        authorName: 'Dikirim secara Anonim',
        authorHandle: '2 jam lalu • [Base Talkie (-Ikie!)]',
        timeAgo: '2 jam lalu',
        targetTitle: '[Ikie] Buat anak Teknik Informatika angkatan 23',
        content: 'Semangat buat yang lagi ngerjain tugas besar minggu ini! Jangan lupa istirahat dan makan teratur yaa, kita pasti bisa lewatin semester ini bareng-bareng! ✨',
        tag: '#Curhat',
        category: 'Curhat',
        baseType: 'Base Talkie (-Ikie!)',
        isAnonymous: true,
        allowComments: true,
        likesCount: 24,
        isLiked: false,
        repliesCount: 1,
        repostCount: 5,
        isReposted: false,
        isSaved: false,
        isUserPost: false,
        comments: [
          MenfessComment(
            id: 'c_seed_1',
            authorName: 'mindcast (Kamu)',
            timeAgo: '1 jam lalu',
            text: 'Aamiin! Makasih banyak ya kak buat semangatnya, relate banget 😭🔥',
            likesCount: 3,
            isLiked: false,
            avatarInitials: 'MC',
            avatarBgColor: const Color(0xFF38BDF8),
          ),
        ],
      ),
    );
  }

  // Create & Publish new Menfess
  MenfessPost addPost({
    required String content,
    String? target,
    required String tag,
    String category = 'Curhat',
    required String baseType,
    required bool isAnonymous,
    required bool allowComments,
    String? imagePath,
    String? videoPath,
  }) {
    final newId = 'menfess_${DateTime.now().millisecondsSinceEpoch}';
    final targetTitle = (target != null && target.trim().isNotEmpty)
        ? '[Ikie] ${target.trim()}'
        : null;

    final newPost = MenfessPost(
      id: newId,
      authorName: isAnonymous
          ? 'Dikirim secara Anonim'
          : 'Dikirim publik (@mindcast)',
      authorHandle: 'Baru saja • [$baseType]',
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
      comments: [],
    );

    // Prepend to posts list so it appears at top
    _posts.insert(0, newPost);
    notifyListeners();
    return newPost;
  }

  // Ensure post exists in store
  MenfessPost _ensurePostExists(String postId) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1) return _posts[index];
    final post = MenfessPost(
      id: postId,
      authorName: 'Pengguna Talkie',
      authorHandle: '@talkie_user',
      timeAgo: 'Baru saja',
      content: 'Postingan Talkie',
      tag: '#Talkie',
      likesCount: 0,
      isLiked: false,
      repostCount: 0,
      isReposted: false,
    );
    _posts.add(post);
    return post;
  }

  // Toggle Like on any Post
  void toggleLike(String postId) {
    final post = _ensurePostExists(postId);
    post.isLiked = !post.isLiked;
    if (post.isLiked) {
      post.likesCount += 1;
    } else {
      post.likesCount = (post.likesCount > 0) ? post.likesCount - 1 : 0;
    }
    notifyListeners();
  }

  // Toggle Repost on any Post
  void toggleRepost(String postId) {
    final post = _ensurePostExists(postId);
    post.isReposted = !post.isReposted;
    if (post.isReposted) {
      post.repostCount += 1;
    } else {
      post.repostCount = (post.repostCount > 0) ? post.repostCount - 1 : 0;
    }
    notifyListeners();
  }

  // Toggle Bookmark/Save
  void toggleSave(String postId) {
    final post = _ensurePostExists(postId);
    post.isSaved = !post.isSaved;
    notifyListeners();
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

  // Add Comment to Menfess
  void addComment(String postId, String commentText, {String? imagePath}) {
    final trimmed = commentText.trim();
    final hasImage = imagePath != null && imagePath.isNotEmpty;
    if (trimmed.isEmpty && !hasImage) return;
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1) {
      final post = _posts[index];
      final newComment = MenfessComment(
        id: 'c_${DateTime.now().millisecondsSinceEpoch}',
        authorName: 'mindcast (Kamu)',
        timeAgo: 'Baru saja',
        text: trimmed,
        likesCount: 0,
        isLiked: false,
        avatarInitials: 'MC',
        avatarBgColor: const Color(0xFF38BDF8),
        imagePath: imagePath,
      );
      post.comments.add(newComment);
      post.repliesCount += 1;
      notifyListeners();
    }
  }

  // Toggle Like on Comment
  void toggleCommentLike(String postId, String commentId) {
    final postIndex = _posts.indexWhere((p) => p.id == postId);
    if (postIndex != -1) {
      final post = _posts[postIndex];
      final commentIndex = post.comments.indexWhere((c) => c.id == commentId);
      if (commentIndex != -1) {
        final comment = post.comments[commentIndex];
        comment.isLiked = !comment.isLiked;
        if (comment.isLiked) {
          comment.likesCount += 1;
        } else {
          comment.likesCount = (comment.likesCount > 0)
              ? comment.likesCount - 1
              : 0;
        }
        notifyListeners();
      }
    }
  }

  // Add nested reply to a comment (TikTok-style)
  void addReply(
    String postId,
    String parentCommentId,
    String replyText, {
    String? replyToUser,
    String? imagePath,
  }) {
    final trimmed = replyText.trim();
    final hasImage = imagePath != null && imagePath.isNotEmpty;
    if (trimmed.isEmpty && !hasImage) return;
    final postIndex = _posts.indexWhere((p) => p.id == postId);
    if (postIndex != -1) {
      final post = _posts[postIndex];
      final commentIndex = post.comments.indexWhere(
        (c) => c.id == parentCommentId,
      );
      if (commentIndex != -1) {
        final parentComment = post.comments[commentIndex];
        final newReply = MenfessComment(
          id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
          authorName: 'mindcast (Kamu)',
          timeAgo: 'Baru saja',
          text: trimmed,
          likesCount: 0,
          isLiked: false,
          avatarInitials: 'MC',
          avatarBgColor: const Color(0xFF38BDF8),
          replyToUser: replyToUser ?? parentComment.authorName,
          imagePath: imagePath,
        );
        parentComment.replies.add(newReply);
        post.repliesCount += 1;
        notifyListeners();
      }
    }
  }

  // Toggle Like on a nested Reply
  void toggleReplyLike(String postId, String parentCommentId, String replyId) {
    final postIndex = _posts.indexWhere((p) => p.id == postId);
    if (postIndex != -1) {
      final post = _posts[postIndex];
      final commentIndex = post.comments.indexWhere(
        (c) => c.id == parentCommentId,
      );
      if (commentIndex != -1) {
        final parentComment = post.comments[commentIndex];
        final replyIndex = parentComment.replies.indexWhere(
          (r) => r.id == replyId,
        );
        if (replyIndex != -1) {
          final reply = parentComment.replies[replyIndex];
          reply.isLiked = !reply.isLiked;
          if (reply.isLiked) {
            reply.likesCount += 1;
          } else {
            reply.likesCount = (reply.likesCount > 0)
                ? reply.likesCount - 1
                : 0;
          }
          notifyListeners();
        }
      }
    }
  }

  MenfessPost? getPostById(String postId) {
    try {
      return _posts.firstWhere((p) => p.id == postId);
    } catch (_) {
      return null;
    }
  }
}
