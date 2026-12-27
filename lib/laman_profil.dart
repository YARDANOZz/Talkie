// ignore_for_file: camel_case_types

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_beranda.dart';
import 'package:talkie/laman_buat_menfess.dart';
import 'package:talkie/laman_detail_menfess.dart';
import 'package:talkie/laman_edit_profil.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/widgets/content_actions.dart';
import 'package:talkie/widgets/menfess_video_player.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_profil extends StatefulWidget {
  final bool showBottomBar;
  final VoidCallback? onBackToBeranda;
  final VoidCallback? onGoToCari;
  final VoidCallback? onGoToPesan;

  const laman_profil({
    super.key,
    this.showBottomBar = true,
    this.onBackToBeranda,
    this.onGoToCari,
    this.onGoToPesan,
  });

  @override
  State<laman_profil> createState() => _laman_profilState();
}

class _laman_profilState extends State<laman_profil> {
  Future<void> _handleToggleLike(String postId) async {
    final result = await MenfessStore.instance.toggleLike(postId);
    if (!mounted || result.success) return;
    final message = result.errorMessage?.trim() ?? '';
    if (message.contains('masih diproses')) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFEF4444),
        content: Text(
          message.isNotEmpty ? message : 'Gagal memperbarui suka.',
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
        ),
      ),
    );
  }

  int _selectedSubTabIndex =
      0; // 0: Menfess Saya, 1: Postingan Ulang, 2: Balasan Saya
  int _selectedNavIndex = 3; // 3: Profil

  final List<String> _subTabs = [
    'Menfess Saya',
    'Postingan Ulang',
    'Balasan Saya',
  ];

  @override
  void initState() {
    super.initState();
    unawaited(
      DatabaseApiService.instance.fetchUserProfile(UserSession.instance.email),
    );
  }

  void _openBuatMenfess() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const laman_buat_menfess(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;
          final tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  void _openDetailMenfess(String postId) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            laman_detail_menfess(postId: postId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;
          final tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([MenfessStore.instance, UserSession.instance]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF080C14),
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ===== Header Title: Profil Saya =====
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                    child: Text(
                      'Profil Saya',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),

                  // ===== User Profile Header Info =====
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        // Avatar Circle
                        UserAvatar(
                          memoryBytes: UserSession.instance.localAvatarBytes,
                          avatarUrl: UserSession.instance.avatarUrl,
                          initials: UserSession.instance.avatarInitials,
                          size: 62,
                          fontSize: 22,
                        ),

                        const SizedBox(width: 14),

                        // Username, Handle & Campus Tag
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedBuilder(
                                animation: UserSession.instance,
                                builder: (context, _) => Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      UserSession.instance.displayName,
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      UserSession.instance.handle,
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFF64748B),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF131A28),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFF222E42),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.school_outlined,
                                      size: 13,
                                      color: Color(0xFF38BDF8),
                                    ),
                                    const SizedBox(width: 4),
                                    AnimatedBuilder(
                                      animation: UserSession.instance,
                                      builder: (context, _) => Text(
                                        UserSession.instance.roleLabel,
                                        style: GoogleFonts.poppins(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Edit Profil Button
                        GestureDetector(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const laman_edit_profil(),
                              ),
                            );
                            if (mounted) setState(() {});
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF131A28),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFF222E42),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              'Edit Profil',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ===== User Bio =====
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      UserSession.instance.bio,
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF94A3B8),
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ===== Stats Container (Mengikuti | Pengikut | Teman | Menfess) =====
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F1523),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF1D283C),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${UserSession.instance.followingCount}',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Mengikuti',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 30,
                          width: 1,
                          color: const Color(0xFF1D283C),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${UserSession.instance.followersCount}',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pengikut',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 30,
                          width: 1,
                          color: const Color(0xFF1D283C),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${UserSession.instance.friendsCount}',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Teman',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 30,
                          width: 1,
                          color: const Color(0xFF1D283C),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${MenfessStore.instance.userPosts.length}',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Menfess',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ===== Sub-Tabs Bar (Menfess Saya | Postingan Ulang | Balasan Saya) =====
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(_subTabs.length, (index) {
                        final isSelected = _selectedSubTabIndex == index;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedSubTabIndex = index;
                            });
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            children: [
                              Text(
                                _subTabs[index],
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? const Color(0xFF38BDF8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                height: 2,
                                width: isSelected ? 48 : 0,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF38BDF8)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ===== Feed Posts under Active Sub-Tab =====
                  _buildSubTabFeed(),
                ],
              ),
            ),
          ),
          bottomNavigationBar: widget.showBottomBar
              ? _buildBottomNavigationBar()
              : null,
        );
      },
    );
  }

  Widget _buildSubTabFeed() {
    // Sub-tab 0: Menfess Saya (Otomatis menampilkan postingan baru user di paling atas!)
    if (_selectedSubTabIndex == 0) {
      final userPosts = MenfessStore.instance.userPosts;
      if (userPosts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Center(
            child: Text(
              'Belum ada menfess yang kamu buat.\nYuk buat menfess pertamamu!',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
        );
      }
      return Column(
        children: userPosts.map((post) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildProfilePostCard(
              postId: post.id,
              avatarChild: post.isAnonymous
                  ? const Icon(
                      Icons.theater_comedy_rounded,
                      size: 20,
                      color: Colors.white,
                    )
                  : Text(
                      UserSession.instance.avatarInitials,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
              avatarGradient: post.isAnonymous
                  ? const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              avatarColor: post.isAnonymous ? null : const Color(0xFF38BDF8),
              authorName: post.authorName,
              timestampText: post.authorHandle,
              targetTitle: post.targetTitle,
              tag: post.tag,
              bodyText: post.content,
              likesCount: '${post.likesCount}',
              repliesCount:
                  '${post.repliesCount > 0 ? post.repliesCount : post.comments.length} Balasan',
              repostCount: '${post.repostCount}',
            ),
          );
        }).toList(),
      );
    }

    // Sub-tab 1: Postingan Ulang (Dynamic from MenfessStore)
    if (_selectedSubTabIndex == 1) {
      final repostedPosts = MenfessStore.instance.repostedPosts;
      if (repostedPosts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF131A28),
                    border: Border.all(
                      color: const Color(0xFF222E42),
                      width: 1.2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.repeat_rounded,
                    size: 26,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Belum ada postingan ulang',
                  style: GoogleFonts.poppins(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Tekan ikon posting ulang pada postingan untuk membagikannya di sini.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        children: repostedPosts.map((post) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildProfilePostCard(
              postId: post.id,
              avatarChild: post.isAnonymous
                  ? const Icon(
                      Icons.theater_comedy_rounded,
                      size: 20,
                      color: Colors.white,
                    )
                  : Text(
                      post.authorName.contains('@')
                          ? UserSession.instance.avatarInitials
                          : (post.authorName.isNotEmpty
                                ? post.authorName[0].toUpperCase()
                                : 'U'),
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
              avatarGradient: post.isAnonymous
                  ? const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              avatarColor: post.isAnonymous ? null : const Color(0xFF1E3A8A),
              authorName: post.authorName,
              timestampText: post.authorHandle,
              targetTitle: post.targetTitle,
              tag: post.tag,
              bodyText: post.content,
              imagePath: post.imagePath,
              videoPath: post.videoPath,
              likesCount: post.formattedLikes,
              repliesCount:
                  '${post.repliesCount > 0 ? post.repliesCount : post.comments.length} Balasan',
              repostCount: post.formattedReposts,
              repostColor: const Color(0xFF10B981),
            ),
          );
        }).toList(),
      );
    }

    // Sub-tab 2: Balasan Saya (Dinamis dari balasan user)
    final repliedPosts = MenfessStore.instance.userRepliedPosts;
    if (repliedPosts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF131A28),
                  border: Border.all(
                    color: const Color(0xFF222E42),
                    width: 1.2,
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 26,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Belum ada balasan',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Balasan yang kamu kirimkan ke menfess warga akan muncul di sini.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: const Color(0xFF64748B),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: repliedPosts.map((post) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _buildProfilePostCard(
            postId: post.id,
            avatarChild: post.isAnonymous
                ? const Icon(
                    Icons.theater_comedy_rounded,
                    size: 20,
                    color: Colors.white,
                  )
                : Text(
                    UserSession.instance.avatarInitials,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
            avatarGradient: post.isAnonymous
                ? const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            avatarColor: post.isAnonymous ? null : const Color(0xFF1E3A8A),
            authorName: post.authorName,
            timestampText: post.authorHandle,
            targetTitle: post.targetTitle,
            tag: post.tag,
            bodyText: post.content,
            likesCount: post.formattedLikes,
            repliesCount:
                '${post.repliesCount > 0 ? post.repliesCount : post.comments.length} Balasan',
            repostCount: post.formattedReposts,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildProfilePostCard({
    String? postId,
    Widget? avatarChild,
    Color? avatarColor,
    Gradient? avatarGradient,
    String? targetTitle,
    required String authorName,
    required String timestampText,
    required String tag,
    required String bodyText,
    String? imagePath,
    String? videoPath,
    required String likesCount,
    required String repliesCount,
    required String repostCount,
    Color repostColor = const Color(0xFF94A3B8),
  }) {
    final storePost = postId != null
        ? MenfessStore.instance.getPostById(postId)
        : null;
    final isLiked = storePost?.isLiked ?? false;
    final displayLikes = storePost != null
        ? storePost.formattedLikes
        : likesCount;
    final isReposted =
        storePost?.isReposted ?? (repostColor == const Color(0xFF10B981));
    final displayReposts = storePost != null
        ? storePost.formattedReposts
        : repostCount;
    final resolvedImagePath = imagePath ?? storePost?.imagePath;
    final resolvedVideoPath = videoPath ?? storePost?.videoPath;

    return GestureDetector(
      onTap: () {
        if (postId != null) _openDetailMenfess(postId);
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                if (storePost != null && !storePost.isAnonymous)
                  UserAvatar(
                    memoryBytes: storePost.isUserPost
                        ? UserSession.instance.localAvatarBytes
                        : null,
                    avatarUrl: storePost.isUserPost
                        ? (UserSession.instance.avatarUrl ??
                              storePost.authorAvatarUrl)
                        : storePost.authorAvatarUrl,
                    initials: storePost.isUserPost
                        ? UserSession.instance.avatarInitials
                        : (authorName.isNotEmpty
                              ? authorName[0].toUpperCase()
                              : 'U'),
                    size: 40,
                    fontSize: 13,
                    backgroundColor: avatarColor ?? const Color(0xFF38BDF8),
                  )
                else
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: avatarColor,
                      gradient: avatarGradient,
                    ),
                    alignment: Alignment.center,
                    child: avatarChild,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        authorName,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        timestampText,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      if (isReposted)
                        Text(
                          'Repost • ${repostPrivacyLabel(storePost?.repostPrivacy)}',
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (storePost != null && storePost.isOwner)
                      buildPostMenuButton(context, storePost),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161F30),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF26354D),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        tag,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF94A3B8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            if (targetTitle != null && targetTitle.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF131F37),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  targetTitle,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF38BDF8),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Body Text
            Text(
              bodyText,
              style: GoogleFonts.poppins(
                fontSize: 13,
                height: 1.45,
                color: const Color(0xFFE2E8F0),
              ),
            ),

            // Optional Image
            if (resolvedImagePath != null && resolvedImagePath.isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: resolvedImagePath.startsWith('assets/')
                    ? Image.asset(
                        resolvedImagePath,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      )
                    : (resolvedImagePath.startsWith('https://') ||
                          resolvedImagePath.startsWith('http://') ||
                          resolvedImagePath.startsWith('blob:'))
                    ? Image.network(
                        resolvedImagePath,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      )
                    : kIsWeb
                    ? const SizedBox.shrink()
                    : Image.file(
                        File(resolvedImagePath),
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
              ),
            ],

            if (resolvedVideoPath != null && resolvedVideoPath.isNotEmpty) ...[
              const SizedBox(height: 10),
              MenfessVideoPlayer(videoPath: resolvedVideoPath, maxHeight: 280),
            ],

            const SizedBox(height: 14),

            // Reactions Row
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    if (postId != null) {
                      unawaited(_handleToggleLike(postId));
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      Icon(
                        isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 17,
                        color: isLiked
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        displayLikes,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isLiked
                              ? const Color(0xFFEF4444)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                GestureDetector(
                  onTap: () {
                    if (postId != null) _openDetailMenfess(postId);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        repliesCount,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                GestureDetector(
                  onTap: () {
                    if (postId != null && storePost != null) {
                      showRepostPrivacySheet(context, storePost);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        size: 17,
                        color: isReposted
                            ? const Color(0xFF10B981)
                            : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        displayReposts,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: isReposted
                              ? const Color(0xFF10B981)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Container(
                      width: 6.5,
                      height: 6.5,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF10B981),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Publik',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Bottom Navigation Bar
  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF070B13),
        border: Border(top: BorderSide(color: Color(0xFF161F2E), width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Navigation Items Row
              Row(
                children: [
                  // Beranda
                  Expanded(
                    child: _buildNavItem(
                      index: 0,
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Beranda',
                    ),
                  ),

                  // Cari
                  Expanded(
                    child: _buildNavItem(
                      index: 1,
                      icon: Icons.search_rounded,
                      activeIcon: Icons.search_rounded,
                      label: 'Cari',
                    ),
                  ),

                  // Center Gap for (+) FAB
                  const SizedBox(width: 72),

                  // Pesan
                  Expanded(
                    child: _buildNavItem(
                      index: 2,
                      icon: Icons.chat_bubble_outline_rounded,
                      activeIcon: Icons.chat_bubble_rounded,
                      label: 'Pesan',
                    ),
                  ),

                  // Profil
                  Expanded(
                    child: _buildNavItem(
                      index: 3,
                      icon: Icons.account_circle_outlined,
                      activeIcon: Icons.account_circle_rounded,
                      label: 'Profil',
                    ),
                  ),
                ],
              ),

              // Center (+) Button
              Positioned(
                top: -24,
                child: GestureDetector(
                  onTap: _openBuatMenfess,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF3B82F6),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF3B82F6)
                              .withValues(alpha: 0.45),
                          blurRadius: 18,
                          spreadRadius: 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.add, size: 34, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Individual Nav Item
  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _selectedNavIndex == index;
    final color = isSelected
        ? const Color(0xFF38BDF8)
        : const Color(0xFF64748B);

    return GestureDetector(
      onTap: () {
        if (index == 0) {
          if (widget.onBackToBeranda != null) {
            widget.onBackToBeranda!();
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const laman_beranda(initialNavIndex: 0),
              ),
            );
          }
        } else if (index == 1) {
          if (widget.onGoToCari != null) {
            widget.onGoToCari!();
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const laman_beranda(initialNavIndex: 1),
              ),
            );
          }
        } else if (index == 2) {
          if (widget.onGoToPesan != null) {
            widget.onGoToPesan!();
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const laman_beranda(initialNavIndex: 2),
              ),
            );
          }
        } else {
          setState(() {
            _selectedNavIndex = index;
          });
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(isSelected ? activeIcon : icon, size: 24, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
