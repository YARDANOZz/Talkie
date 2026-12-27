// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_detail_menfess.dart';
import 'package:talkie/laman_isi_pesan.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/chat_store.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_profil_user extends StatefulWidget {
  final String userEmail;
  final TalkieRemoteUser? initialUser;

  const laman_profil_user({
    super.key,
    required this.userEmail,
    this.initialUser,
  });

  @override
  State<laman_profil_user> createState() => _laman_profil_userState();
}

class _laman_profil_userState extends State<laman_profil_user> {
  TalkieRemoteUser? _user;
  List<MenfessPost> _posts = [];
  List<MenfessPost> _repostedPosts = [];
  bool _isLoading = true;
  bool _isFollowLoading = false;
  bool _isGreetingLoading = false;
  int _loadRequestVersion = 0;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final requestVersion = ++_loadRequestVersion;
    final res = await DatabaseApiService.instance.fetchUserDetail(
      widget.userEmail,
      viewerEmail: requestEmail,
    );
    if (!mounted ||
        UserSession.instance.email != requestEmail ||
        UserSession.instance.firebaseUid != requestUid ||
        requestVersion != _loadRequestVersion) {
      return;
    }
    setState(() {
      if (res != null) {
        _user = res.user;
        _posts = res.posts;
        _repostedPosts = res.repostedPosts;
      }
      _isLoading = false;
    });
  }

  Future<void> _handleFollowToggle() async {
    if (_user == null || _isFollowLoading) return;
    final targetEmail = _user!.email;
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    setState(() => _isFollowLoading = true);

    final result = await DatabaseApiService.instance.toggleFollow(
      followerEmail: requestEmail,
      targetEmail: targetEmail,
    );

    if (!mounted ||
        UserSession.instance.email != requestEmail ||
        UserSession.instance.firebaseUid != requestUid ||
        _user?.email != targetEmail) {
      return;
    }
    setState(() {
      _isFollowLoading = false;
      if (result != null) {
        final old = _user!;
        _user = TalkieRemoteUser(
          id: old.id,
          email: old.email,
          handle: old.handle,
          displayName: old.displayName,
          bio: old.bio,
          avatarUrl: old.avatarUrl,
          campusShortName: old.campusShortName,
          campusFullName: old.campusFullName,
          angkatan: old.angkatan,
          roleLabel: old.roleLabel,
          isFollowing: result.isFollowing,
          isFollower: result.isFollower,
          isFriend: result.isFriend,
          followStatus: result.followStatus,
          followersCount: result.followersCount,
          followingCount: result.followingCount,
          friendsCount: result.friendsCount,
          menfessCount: old.menfessCount,
          likesCount: old.likesCount,
        );
      }
    });

    if (result != null) {
      await _loadDetail();
      if (!mounted) return;
    }

    if (result != null && result.isFriend && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF10B981),
          content: Text(
            'Kalian sekarang berteman! Kamu bisa langsung menyapa di Pesan.',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
          ),
        ),
      );
    }
  }

  Future<void> _handleGreetOrChat({bool sendGreeting = false}) async {
    if (_user == null || _isGreetingLoading) return;
    final targetEmail = _user!.email;
    final targetName = _user!.effectiveName;
    final targetAvatarUrl = _user!.avatarUrl;
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    setState(() => _isGreetingLoading = true);

    final result = await ChatStore.instance.greetAndOpenChat(
      recipientEmail: targetEmail,
      message: sendGreeting ? '👋 Hai $targetName! Salam kenal!' : null,
      sendGreeting: sendGreeting,
    );

    if (!mounted ||
        UserSession.instance.email != requestEmail ||
        UserSession.instance.firebaseUid != requestUid) {
      return;
    }
    setState(() => _isGreetingLoading = false);

    final room = result.room;
    if (result.success && room != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => laman_isi_pesan(
            chatId: room.id,
            peerEmail: targetEmail,
            name: room.name,
            tag: room.tag,
            status: room.status,
            avatarText: room.avatarText,
            avatarUrl: targetAvatarUrl,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          content: Text(
            result.errorMessage ??
                'Gagal membuka obrolan. Pastikan server Laravel aktif.',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
        ),
      );
    }
  }

  String _followButtonLabel(TalkieRemoteUser user) {
    switch (user.followStatus) {
      case 'friends':
        return 'Teman ✓';
      case 'following':
        return 'Mengikuti';
      case 'follow_back':
        return 'Ikuti Balik';
      default:
        return 'Ikuti';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B101C),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          user?.effectiveHandle ?? 'Profil Pengguna',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _isLoading && user == null
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
            )
          : user == null
              ? Center(
                  child: Text(
                    'Profil pengguna tidak ditemukan.',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF64748B),
                      fontSize: 13,
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: const Color(0xFF38BDF8),
                  backgroundColor: const Color(0xFF0F1523),
                  onRefresh: _loadDetail,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Avatar + Name + Handle + Campus Badge (TikTok-style center header)
                        UserAvatar(
                          avatarUrl: user.avatarUrl,
                          initials: user.initials,
                          size: 88,
                          fontSize: 28,
                          border: Border.all(
                            color: user.isFriend
                                ? const Color(0xFF10B981)
                                : const Color(0xFF38BDF8),
                            width: 2.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user.effectiveName,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          user.effectiveHandle,
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131A28),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF222E42)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.school_outlined,
                                size: 14,
                                color: Color(0xFF38BDF8),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                user.roleLabel.isNotEmpty
                                    ? user.roleLabel
                                    : user.campusShortName,
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF94A3B8),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // TikTok-style Follow/Friends Stats Row
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F1523),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF1D283C)),
                          ),
                          child: Row(
                            children: [
                              _buildStatCell('${user.followingCount}', 'Mengikuti'),
                              _statDivider(),
                              _buildStatCell('${user.followersCount}', 'Pengikut'),
                              _statDivider(),
                              _buildStatCell('${user.friendsCount}', 'Teman'),
                              _statDivider(),
                              _buildStatCell('${user.likesCount}', 'Suka'),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Action Buttons (TikTok-style: Ikuti / Ikuti Balik / Teman + Sapa / Pesan)
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: SizedBox(
                                height: 46,
                                child: ElevatedButton.icon(
                                  onPressed: _isFollowLoading
                                      ? null
                                      : _handleFollowToggle,
                                  icon: Icon(
                                    user.isFriend
                                        ? Icons.people_alt_rounded
                                        : user.isFollowing
                                            ? Icons.check_rounded
                                            : Icons.person_add_alt_1_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  label: Text(
                                    _followButtonLabel(user),
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: user.isFriend
                                        ? const Color(0xFF059669)
                                        : user.isFollowing
                                            ? const Color(0xFF1E293B)
                                            : const Color(0xFF2563EB),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 46,
                                child: ElevatedButton.icon(
                                  onPressed: _isGreetingLoading
                                      ? null
                                      : () => _handleGreetOrChat(
                                            sendGreeting: true,
                                          ),
                                  icon: const Text(
                                    '👋',
                                    style: TextStyle(fontSize: 15),
                                  ),
                                  label: Text(
                                    'Sapa',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF131D33),
                                    side: const BorderSide(
                                      color: Color(0xFF38BDF8),
                                      width: 1.2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Bio
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F1523),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF1D283C)),
                          ),
                          child: Text(
                            (user.bio != null && user.bio!.trim().isNotEmpty)
                                ? user.bio!.trim()
                                : '${user.roleLabel} | Aktif di Talkie',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFCBD5E1),
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        // Public Menfess Section
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Menfess Publik (${_posts.length})',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (_posts.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 34),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F1523),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFF1D283C)),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.dynamic_feed_rounded,
                                  color: Color(0xFF64748B),
                                  size: 30,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Belum ada menfess publik',
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF64748B),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ..._posts.map((post) => _buildPostItem(post)),

                        if (_repostedPosts.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Postingan Ulang (${_repostedPosts.length})',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._repostedPosts.map(
                            (post) => _buildPostItem(post, isRepost: true),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildStatCell(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: const Color(0xFF64748B),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statDivider() => Container(
        height: 28,
        width: 1,
        color: const Color(0xFF1D283C),
      );

  Widget _buildPostItem(MenfessPost post, {bool isRepost = false}) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => laman_detail_menfess(postId: post.id),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRepost
                ? const Color(0xFF10B981).withValues(alpha: 0.35)
                : const Color(0xFF1D283C),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (isRepost) ...[
                      const Icon(
                        Icons.repeat_rounded,
                        size: 13,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      post.timeAgo,
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF64748B),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161F30),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    post.tag,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF38BDF8),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              post.content,
              style: GoogleFonts.poppins(
                color: const Color(0xFFE2E8F0),
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.favorite_border_rounded,
                  size: 15,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 4),
                Text(
                  '${post.likesCount}',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF94A3B8),
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 15,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 4),
                Text(
                  '${post.repliesCount} Balasan',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF94A3B8),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
