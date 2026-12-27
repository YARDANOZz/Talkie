// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_detail_menfess.dart';
import 'package:talkie/laman_isi_pesan.dart';
import 'package:talkie/laman_profil_user.dart';
import 'package:talkie/services/chat_store.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/services/notification_service.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_notifikasi extends StatefulWidget {
  const laman_notifikasi({super.key});

  @override
  State<laman_notifikasi> createState() => _laman_notifikasiState();
}

class _laman_notifikasiState extends State<laman_notifikasi> {
  int _selectedTabIndex = 0;

  final List<String> _tabs = [
    'Semua',
    'Pesan',
    'Postingan',
    'Suka & Komentar',
    'Pengikut',
  ];

  @override
  void initState() {
    super.initState();
    NotificationService.instance.fetchFromServer();
  }

  List<TalkieNotification> _getFilteredNotifications(
    List<TalkieNotification> all,
  ) {
    switch (_selectedTabIndex) {
      case 1:
        return all.where((n) => n.type == 'message').toList();
      case 2:
        return all.where((n) => n.type == 'friend_post').toList();
      case 3:
        return all
            .where((n) => n.type == 'like' || n.type == 'comment')
            .toList();
      case 4:
        return all
            .where((n) => n.type == 'follow' || n.type == 'follow_back')
            .toList();
      case 0:
      default:
        return all;
    }
  }

  Future<void> _onNotificationTap(TalkieNotification item) async {
    await NotificationService.instance.markAsRead(item.id);
    if (!mounted) return;

    if (item.type == 'message' &&
        item.relatedChatId != null &&
        item.relatedChatId!.isNotEmpty) {
      await ChatStore.instance.fetchChatRoom(item.relatedChatId!);
      if (!mounted) return;
      final room = ChatStore.instance.getChatById(item.relatedChatId!);
      if (room != null) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => laman_isi_pesan(
              chatId: room.id,
              peerEmail: room.peerEmail ?? item.actorEmail,
              name: room.name,
              tag: room.tag,
              status: room.status,
              avatarText: room.avatarText,
              avatarUrl: room.avatarUrl ?? item.actorAvatarUrl,
            ),
          ),
        );
        return;
      }
    }

    if ((item.type == 'friend_post' ||
            item.type == 'like' ||
            item.type == 'comment') &&
        item.relatedPostId != null &&
        item.relatedPostId!.isNotEmpty) {
      await MenfessStore.instance.fetchSinglePost(item.relatedPostId!);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              laman_detail_menfess(postId: item.relatedPostId!),
        ),
      );
      return;
    }

    if ((item.type == 'follow' || item.type == 'follow_back') &&
        item.actorEmail != null &&
        item.actorEmail!.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              laman_profil_user(userEmail: item.actorEmail!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: NotificationService.instance,
      builder: (context, _) {
        final all = NotificationService.instance.items;
        final filtered = _getFilteredNotifications(all);
        final unreadCount = NotificationService.instance.unreadCount;

        return Scaffold(
          backgroundColor: const Color(0xFF080C14),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ===== Top Bar =====
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        behavior: HitTestBehavior.opaque,
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Notifikasi',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (unreadCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$unreadCount Baru',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF93C5FD),
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (unreadCount > 0)
                        GestureDetector(
                          onTap: () =>
                              NotificationService.instance.markAllAsRead(),
                          child: Text(
                            'Tandai dibaca',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF38BDF8),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ===== Category Filter Tabs =====
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: List.generate(_tabs.length, (index) {
                      final isSelected = _selectedTabIndex == index;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedTabIndex = index;
                            });
                          },
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF131A28),
                              borderRadius: BorderRadius.circular(20),
                              border: isSelected
                                  ? null
                                  : Border.all(
                                      color: const Color(0xFF222E42),
                                      width: 1,
                                    ),
                            ),
                            child: Text(
                              _tabs[index],
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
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

                const SizedBox(height: 6),

                // ===== Notifications List =====
                Expanded(
                  child: RefreshIndicator(
                    color: const Color(0xFF38BDF8),
                    backgroundColor: const Color(0xFF0F1523),
                    onRefresh: () =>
                        NotificationService.instance.fetchFromServer(),
                    child: filtered.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            children: [
                              const SizedBox(height: 110),
                              Center(
                                child: Column(
                                  children: [
                                    Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: const Color(0xFF131A28),
                                        border: Border.all(
                                          color: const Color(0xFF1E293B),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.notifications_none_rounded,
                                        color: Color(0xFF64748B),
                                        size: 30,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Belum Ada Notifikasi',
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 36,
                                      ),
                                      child: Text(
                                        'Notifikasi pesan masuk, postingan teman, suka, komentar, dan pengikut baru akan muncul di sini.',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) =>
                                _buildCard(filtered[index]),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(TalkieNotification item) {
    final badgeIcon = switch (item.type) {
      'message' => Icons.chat_bubble_rounded,
      'like' => Icons.favorite_rounded,
      'comment' => Icons.mode_comment_rounded,
      'friend_post' => Icons.dynamic_feed_rounded,
      'follow' || 'follow_back' => Icons.person_add_alt_1_rounded,
      _ => Icons.notifications_rounded,
    };

    final badgeColor = switch (item.type) {
      'like' => const Color(0xFFFB7185),
      'follow_back' => const Color(0xFF10B981),
      'message' => const Color(0xFF38BDF8),
      'friend_post' => const Color(0xFFA78BFA),
      _ => const Color(0xFF2563EB),
    };

    final initials = item.actorName.trim().isNotEmpty
        ? item.actorName
            .trim()
            .substring(0, item.actorName.trim().length >= 2 ? 2 : 1)
            .toUpperCase()
        : 'TK';

    return GestureDetector(
      onTap: () => _onNotificationTap(item),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? const Color(0xFF0F1523) : const Color(0xFF121C30),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: item.isRead
                ? const Color(0xFF1D283C)
                : const Color(0xFF2563EB).withValues(alpha: 0.45),
            width: 1.1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                  avatarUrl: item.actorAvatarUrl,
                  initials: initials,
                  size: 44,
                  fontSize: 14,
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF0F1523),
                        width: 2,
                      ),
                    ),
                    child: Icon(badgeIcon, size: 10, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (item.body.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: const Color(0xFFCBD5E1),
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    item.timeAgo,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (!item.isRead)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 4),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF38BDF8),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
