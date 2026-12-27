// ignore_for_file: camel_case_types

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_buat_menfess.dart';
import 'package:talkie/laman_cari.dart';
import 'package:talkie/laman_detail_menfess.dart';
import 'package:talkie/laman_notifikasi.dart';
import 'package:talkie/laman_pesan.dart';
import 'package:talkie/laman_profil.dart';
import 'package:talkie/laman_profil_user.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/services/notification_service.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/widgets/content_actions.dart';
import 'package:talkie/widgets/menfess_video_player.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_beranda extends StatefulWidget {
  final int initialCategoryIndex;
  final int initialNavIndex;

  const laman_beranda({
    super.key,
    this.initialCategoryIndex = 0,
    this.initialNavIndex = 0,
  });

  @override
  State<laman_beranda> createState() => _laman_berandaState();
}

class _laman_berandaState extends State<laman_beranda> {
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

  late int _selectedCategoryIndex;
  int _selectedNavIndex = 0;

  final List<String> _categories = [
    'Semua',
    'Trending',
    'Curhat',
    'Confess',
    'Keluh Kesah',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategoryIndex = widget.initialCategoryIndex;
    _selectedNavIndex = widget.initialNavIndex;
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

  void _openNotifikasi() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const laman_notifikasi(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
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
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 250),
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
          body: _selectedNavIndex == 1
              ? const laman_cari(showBottomBar: false)
              : _selectedNavIndex == 2
              ? const laman_pesan(showBottomBar: false)
              : _selectedNavIndex == 3
              ? const laman_profil(showBottomBar: false)
              : SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      // ===== Top Bar (Logo + Notification) =====
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 20,
                          right: 20,
                          top: 8,
                          bottom: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Spacer penyeimbang kiri agar logo tepat di tengah
                            const SizedBox(width: 36),

                            // ===== Logo TalKIe + Chat Bubble Icon =====
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TalKIe',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF587DBD),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Transform.translate(
                                  offset: const Offset(4, 3),
                                  child: Image.asset(
                                    'assets/images/logo_chat.png',
                                    width: 22,
                                    height: 18,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.chat_bubble,
                                        size: 16,
                                        color: Color(0xFF587DBD),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),

                            // ===== Notification Bell Icon with Live Badge =====
                            AnimatedBuilder(
                              animation: NotificationService.instance,
                              builder: (context, _) {
                                final unread =
                                    NotificationService.instance.unreadCount;
                                return GestureDetector(
                                  onTap: _openNotifikasi,
                                  behavior: HitTestBehavior.opaque,
                                  child: SizedBox(
                                    width: 38,
                                    height: 38,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        const Icon(
                                          Icons.notifications_none_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                        if (unread > 0)
                                          Positioned(
                                            top: 4,
                                            right: 3,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4.5,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEF4444),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                unread > 99 ? '99+' : '$unread',
                                                style: GoogleFonts.poppins(
                                                  color: Colors.white,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      // ===== Filter Categories Bar (Horizontal Pills) =====
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: List.generate(_categories.length, (index) {
                            final isSelected = _selectedCategoryIndex == index;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedCategoryIndex = index;
                                  });
                                },
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF2563EB)
                                        : const Color(0xFF131A28),
                                    borderRadius: BorderRadius.circular(24),
                                    border: isSelected
                                        ? null
                                        : Border.all(
                                            color: const Color(0xFF222E42),
                                            width: 1,
                                          ),
                                  ),
                                  child: Text(
                                    _categories[index],
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),

                      const SizedBox(height: 4),

                      // ===== Posts Feed (Scrollable List per Category) =====
                      Expanded(
                        child: RefreshIndicator(
                          color: const Color(0xFF38BDF8),
                          backgroundColor: const Color(0xFF0F1523),
                          onRefresh: () =>
                              MenfessStore.instance.fetchFromServer(),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: _buildFeedForSelectedCategory(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

          // ===== Bottom Navigation Bar + Protruding (+) FAB =====
          bottomNavigationBar: _buildBottomNavigationBar(),
        );
      },
    );
  }

  // ==========================================
  // Router for category feed
  // ==========================================
  Widget _buildFeedForSelectedCategory() {
    switch (_selectedCategoryIndex) {
      case 1:
        return _buildTrendingFeed();
      case 2:
        return _buildCurhatFeed();
      case 3:
        return _buildConfessFeed();
      case 4:
        return _buildKeluhKesahFeed();
      case 0:
      default:
        return _buildSemuaFeed();
    }
  }

  // ==========================================
  // Empty State Widget
  // ==========================================
  Widget _buildEmptyFeedState({
    required String title,
    required String subtitle,
    IconData icon = Icons.dynamic_feed_rounded,
  }) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF131A28),
                border: Border.all(color: const Color(0xFF1E293B), width: 1.2),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 30, color: const Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: _openBuatMenfess,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Kirim Menfess',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // FEED 0: SEMUA (Hanya menyisakan postingan yang dibuat user)
  // ==========================================================
  Widget _buildSemuaFeed() {
    final posts = MenfessStore.instance.posts;

    if (posts.isEmpty) {
      return _buildEmptyFeedState(
        title: 'Belum Ada Postingan',
        subtitle: 'Jadilah yang pertama mengirim menfess di Talkie!',
      );
    }

    return ListView(
      key: const ValueKey('feed_semua'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        for (final post in posts) ...[
          _buildMenfessCard(post),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  // ==========================================================
  // FEED 1: TRENDING
  // ==========================================================
  Widget _buildTrendingFeed() {
    final posts = MenfessStore.instance.posts
        .where(
          (p) =>
              p.tag.toLowerCase().contains('trending') ||
              p.baseType.toLowerCase().contains('trending') ||
              p.likesCount >= 20,
        )
        .toList();

    if (posts.isEmpty) {
      return _buildEmptyFeedState(
        title: 'Belum Ada Postingan Trending',
        subtitle: 'Postingan yang ramai disukai akan muncul di kategori ini.',
        icon: Icons.local_fire_department_rounded,
      );
    }

    return ListView(
      key: const ValueKey('feed_trending'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        for (final post in posts) ...[
          _buildMenfessCard(post),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  // ==========================================================
  // FEED 2: CURHAT
  // ==========================================================
  Widget _buildCurhatFeed() {
    final posts = MenfessStore.instance.posts
        .where(
          (p) =>
              p.category == 'Curhat' ||
              p.category.toLowerCase().contains('curhat') ||
              p.tag.toLowerCase().contains('curhat') ||
              p.baseType.toLowerCase().contains('curhat'),
        )
        .toList();

    if (posts.isEmpty) {
      return _buildEmptyFeedState(
        title: 'Belum Ada Curhat',
        subtitle:
            'Punya uneg-uneg atau cerita? Tulis curhatanmu secara anonim!',
        icon: Icons.chat_bubble_outline_rounded,
      );
    }

    return ListView(
      key: const ValueKey('feed_curhat'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        for (final post in posts) ...[
          _buildMenfessCard(post),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  // ==========================================================
  // FEED 3: CONFESS
  // ==========================================================
  Widget _buildConfessFeed() {
    final posts = MenfessStore.instance.posts
        .where(
          (p) =>
              p.category == 'Confess' ||
              p.category.toLowerCase().contains('confess') ||
              p.tag.toLowerCase().contains('confess') ||
              p.tag.toLowerCase().contains('asmara') ||
              p.baseType.toLowerCase().contains('confess'),
        )
        .toList();

    if (posts.isEmpty) {
      return _buildEmptyFeedState(
        title: 'Belum Ada Confess',
        subtitle: 'Mau confess ke gebetan atau crush kampus? Kirim sekarang!',
        icon: Icons.favorite_border_rounded,
      );
    }

    return ListView(
      key: const ValueKey('feed_confess'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        for (final post in posts) ...[
          _buildMenfessCard(post),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  // ==========================================================
  // FEED 4: KELUH KESAH
  // ==========================================================
  Widget _buildKeluhKesahFeed() {
    final posts = MenfessStore.instance.posts
        .where(
          (p) =>
              p.category == 'Keluh Kesah' ||
              p.category.toLowerCase().contains('keluh') ||
              p.tag.toLowerCase().contains('keluh') ||
              p.tag.toLowerCase().contains('kesah') ||
              p.tag.toLowerCase().contains('kesal') ||
              p.baseType.toLowerCase().contains('keluh'),
        )
        .toList();

    if (posts.isEmpty) {
      return _buildEmptyFeedState(
        title: 'Belum Ada Keluh Kesah',
        subtitle:
            'Lagi lelah sama tugas kuliah? Tumpahkan keluh kesahmu di sini!',
        icon: Icons.sentiment_dissatisfied_rounded,
      );
    }

    return ListView(
      key: const ValueKey('feed_keluh_kesah'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        for (final post in posts) ...[
          _buildMenfessCard(post),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  // ==========================================================
  // DYNAMIC MENFESS CARD (Created by User via Buat Menfess)
  // ==========================================================
  Widget _buildMenfessCard(MenfessPost post) {
    return GestureDetector(
      onTap: () => _openDetailMenfess(post.id),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Avatar, Name, Handle, Tag
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: (!post.isAnonymous &&
                            post.userEmail != null &&
                            post.userEmail!.isNotEmpty)
                        ? () {
                            if (post.userEmail!.toLowerCase() ==
                                UserSession.instance.email.toLowerCase()) {
                              setState(() => _selectedNavIndex = 3);
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => laman_profil_user(
                                    userEmail: post.userEmail!,
                                  ),
                                ),
                              );
                            }
                          }
                        : null,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      children: [
                        UserAvatar(
                          isAnonymous: post.isAnonymous,
                          memoryBytes: post.isUserPost && !post.isAnonymous
                              ? UserSession.instance.localAvatarBytes
                              : null,
                          avatarUrl: post.isUserPost && !post.isAnonymous
                              ? (UserSession.instance.avatarUrl ??
                                    post.authorAvatarUrl)
                              : post.authorAvatarUrl,
                          initials: post.isUserPost
                              ? UserSession.instance.avatarInitials
                              : (post.authorName.isNotEmpty
                                    ? post.authorName[0].toUpperCase()
                                    : 'T'),
                          size: 44,
                          fontSize: 16,
                        ),

                        const SizedBox(width: 12),

                        // Name & Handle
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      post.authorName,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  if (!post.isAnonymous &&
                                      post.userEmail != null &&
                                      post.userEmail!.toLowerCase() !=
                                          UserSession.instance.email
                                              .toLowerCase()) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      'Lihat Profil',
                                      style: GoogleFonts.poppins(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF38BDF8),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                post.authorHandle,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: const Color(0xFF64748B),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Menu & Tag/Category Chip
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    buildPostMenuButton(context, post),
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
                        post.tag,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF94A3B8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (post.category.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFF2563EB)
                                .withValues(alpha: 0.3),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          post.category,
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF38BDF8),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),

            // Target Title
            if (post.targetTitle != null && post.targetTitle!.isNotEmpty) ...[
              const SizedBox(height: 12),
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
                  post.targetTitle!,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF38BDF8),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Text Content
            Text(
              post.content,
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                height: 1.48,
                color: const Color(0xFFE2E8F0),
                fontWeight: FontWeight.w400,
              ),
            ),

            if (post.imagePath != null && post.imagePath!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 480),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF1D283C), width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: post.imagePath!.startsWith('assets/')
                    ? Image.asset(
                        post.imagePath!,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      )
                    : (post.imagePath!.startsWith('https://') ||
                          post.imagePath!.startsWith('http://') ||
                          post.imagePath!.startsWith('blob:'))
                    ? Image.network(
                        post.imagePath!,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      )
                    : kIsWeb
                    ? const SizedBox.shrink()
                    : Image.file(
                        File(post.imagePath!),
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
              ),
            ],

            if (post.videoPath != null && post.videoPath!.isNotEmpty) ...[
              const SizedBox(height: 12),
              MenfessVideoPlayer(videoPath: post.videoPath!, maxHeight: 400),
            ],

            const SizedBox(height: 16),

            // Bottom Action Row
            Row(
              children: [
                // Like Button
                GestureDetector(
                  onTap: () => unawaited(_handleToggleLike(post.id)),
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      Icon(
                        post.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: post.isLiked
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${post.likesCount}',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: post.isLiked
                              ? const Color(0xFFEF4444)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 18),

                // Balasan / Comment button -> Opens pop komentar!
                GestureDetector(
                  onTap: () => _openDetailMenfess(post.id),
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 17,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${post.repliesCount > 0 ? post.repliesCount : post.comments.length} Komentar',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 18),

                // Repost
                GestureDetector(
                  onTap: () => showRepostPrivacySheet(context, post),
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        size: 18,
                        color: post.isReposted
                            ? const Color(0xFF10B981)
                            : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        post.formattedReposts,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: post.isReposted
                              ? const Color(0xFF10B981)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Publik Indicator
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
                        fontSize: 12,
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

  // ==========================================
  // Bottom Navigation Bar with Protruding Center (+) FAB
  // ============================================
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

                  // Center Gap for the big (+) FAB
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

              // Center Floating Action Button (+) Protruding upward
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

  // Individual Nav Item Widget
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
        setState(() {
          _selectedNavIndex = index;
        });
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
