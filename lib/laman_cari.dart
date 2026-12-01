// ignore_for_file: camel_case_types

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_beranda.dart';
import 'package:talkie/laman_detail_menfess.dart';
import 'package:talkie/laman_pesan.dart';
import 'package:talkie/laman_profil.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/widgets/menfess_video_player.dart';

class laman_cari extends StatefulWidget {
  final bool showBottomBar;
  final VoidCallback? onBackToBeranda;

  const laman_cari({
    super.key,
    this.showBottomBar = true,
    this.onBackToBeranda,
  });

  @override
  State<laman_cari> createState() => _laman_cariState();
}

class _laman_cariState extends State<laman_cari> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedCampusIndex = 0; // 0: Undip, 1: UGM, 2: UI, 3: ITB
  int _selectedNavIndex = 1; // Cari is active

  @override
  void initState() {
    super.initState();
    MenfessStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    MenfessStore.instance.removeListener(_onStoreChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  final List<Map<String, String>> _campusBases = [
    {'title': 'Unimal (Malfess)', 'subtitle': '2.4k curhatan aktif'},
    {'title': 'UGM (UGMfess)', 'subtitle': '3.1k curhatan aktif'},
    {'title': 'UI (UIfess)', 'subtitle': '1.9k curhatan aktif'},
    {'title': 'ITB (ITBfess)', 'subtitle': '1.5k curhatan aktif'},
  ];

  final List<Map<String, String>> _trendingTopics = [
    {
      'category': 'Trending di Undip • Sambat',
      'hashtag': '#PerpusLantai2',
      'count': '842 posts',
    },
    {
      'category': 'Trending Nasional • Akademik',
      'hashtag': '#WarKRSan2026',
      'count': '3.5k posts',
    },
    {
      'category': 'Trending Lintas Kampus • Spotted',
      'hashtag': '#SpottedKacamata',
      'count': '2.1k posts',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== Header Title: Cari & Eksplor =====
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Text(
                  'Cari & Eksplor',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ),

              // ===== Search Bar =====
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF101725),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF1C273B), width: 1),
                ),
                child: TextField(
                  controller: _searchController,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13.5,
                  ),
                  cursorColor: const Color(0xFF38BDF8),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF64748B),
                      size: 22,
                    ),
                    hintText: 'Cari menfess, kampus, atau #tagar...',
                    hintStyle: GoogleFonts.poppins(
                      color: const Color(0xFF64748B),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 8,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ===== Section 1: Jelajahi Base Kampus =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Jelajahi Base Kampus',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2x2 Grid: Base Kampus
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildCampusCard(
                            index: 0,
                            title: _campusBases[0]['title']!,
                            subtitle: _campusBases[0]['subtitle']!,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildCampusCard(
                            index: 1,
                            title: _campusBases[1]['title']!,
                            subtitle: _campusBases[1]['subtitle']!,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildCampusCard(
                            index: 2,
                            title: _campusBases[2]['title']!,
                            subtitle: _campusBases[2]['subtitle']!,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildCampusCard(
                            index: 3,
                            title: _campusBases[3]['title']!,
                            subtitle: _campusBases[3]['subtitle']!,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ===== Section 2: Trending Topik Kampus =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Trending Topik Kampus',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Trending Topics List
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _trendingTopics.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final topic = _trendingTopics[index];
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F1523),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF1D283C),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              topic['category']!,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: const Color(0xFF64748B),
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              topic['hashtag']!,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          topic['count']!,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 28),

              // ===== Section 3: Paling Rame Hari Ini =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Paling Rame Hari Ini',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Card: Sender_Undip
              _buildPopularPostCard(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomBar
          ? _buildBottomNavigationBar()
          : null,
    );
  }

  // Campus Card Widget
  Widget _buildCampusCard({
    required int index,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedCampusIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCampusIndex = index;
        });
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 82,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF131D2D) : const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF38BDF8)
                : const Color(0xFF1D283C),
            width: isSelected ? 1.5 : 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: isSelected
                    ? const Color(0xFF93A7BC)
                    : const Color(0xFF64748B),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Popular Post Card: Dynamically from user's posts
  Widget _buildPopularPostCard() {
    final posts = MenfessStore.instance.posts;
    if (posts.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
        ),
        child: Center(
          child: Column(
            children: [
              const Icon(
                Icons.local_fire_department_outlined,
                size: 36,
                color: Color(0xFF475569),
              ),
              const SizedBox(height: 10),
              Text(
                'Belum ada postingan ramai',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Postingan yang dibuat user akan tampil di sini.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Sort to get top post by interaction
    final sortedPosts = List<MenfessPost>.from(posts)
      ..sort(
        (a, b) => (b.likesCount + b.repostCount + b.comments.length).compareTo(
          a.likesCount + a.repostCount + a.comments.length,
        ),
      );
    final post = sortedPosts.first;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                laman_detail_menfess(postId: post.id),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
          ),
        );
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
            // Header: Avatar, Name, Handle, Tag
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: post.isAnonymous
                        ? const LinearGradient(
                            colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : const LinearGradient(
                            colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                  ),
                  alignment: Alignment.center,
                  child: post.isAnonymous
                      ? const Icon(
                          Icons.theater_comedy_rounded,
                          size: 22,
                          color: Colors.white,
                        )
                      : const Icon(
                          Icons.person_rounded,
                          size: 24,
                          color: Colors.white,
                        ),
                ),

                const SizedBox(width: 12),

                // Name & Handle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.authorName,
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${post.authorHandle} • ${post.timeAgo}',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: const Color(0xFF64748B),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),

                // Tag Chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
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
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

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

            const SizedBox(height: 14),

            // Post Text Content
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
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: post.imagePath!.startsWith('assets/')
                    ? Image.asset(
                        post.imagePath!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 180,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      )
                    : (post.imagePath!.startsWith('blob:') ||
                          post.imagePath!.startsWith('http'))
                    ? Image.network(
                        post.imagePath!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 180,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      )
                    : Image.file(
                        File(post.imagePath!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 180,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
              ),
            ],

            if (post.videoPath != null && post.videoPath!.isNotEmpty) ...[
              const SizedBox(height: 12),
              MenfessVideoPlayer(videoPath: post.videoPath!, maxHeight: 280),
            ],

            const SizedBox(height: 16),

            // Reaction Stats Row
            Row(
              children: [
                // Like Button
                GestureDetector(
                  onTap: () => MenfessStore.instance.toggleLike(post.id),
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

                const SizedBox(width: 20),

                // Balasan
                Row(
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 17,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${post.repliesCount > 0 ? post.repliesCount : post.comments.length} Balasan',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 20),

                // Repost / sync icon
                GestureDetector(
                  onTap: () => MenfessStore.instance.toggleRepost(post.id),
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
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // Bottom Navigation Bar with Protruding Center (+) FAB
  // ==========================================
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
                  onTap: () {},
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
        } else if (index == 2) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const laman_pesan()),
          );
        } else if (index == 3) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const laman_profil()),
          );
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
