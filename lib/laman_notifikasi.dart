// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_detail_menfess.dart';
import 'package:talkie/services/menfess_store.dart';

enum NotifCategory { semua, menfess, balasan, tanggapan, sistem }

class NotificationItem {
  final String id;
  final NotifCategory category;
  final String section; // 'HARI INI' or 'KEMARIN'
  final Widget avatar;
  final Widget content;
  final String time;
  final String? subtitleTag;
  final bool isUnread;
  final String? relatedPostId;

  NotificationItem({
    required this.id,
    required this.category,
    required this.section,
    required this.avatar,
    required this.content,
    required this.time,
    this.subtitleTag,
    this.isUnread = false,
    this.relatedPostId,
  });
}

class laman_notifikasi extends StatefulWidget {
  const laman_notifikasi({super.key});

  @override
  State<laman_notifikasi> createState() => _laman_notifikasiState();
}

class _laman_notifikasiState extends State<laman_notifikasi> {
  int _selectedTabIndex =
      0; // 0: Semua, 1: Menfess, 2: Balasan, 3: Tanggapan, 4: Sistem

  final List<String> _tabs = [
    'Semua',
    'Menfess',
    'Balasan',
    'Tanggapan',
    'Sistem',
  ];

  late List<NotificationItem> _notifications;
  final Set<String> _readIds = {};

  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  void _initNotifications() {
    _notifications = [
      // 1. Anonim #284 (Tanggapan - HARI INI)
      NotificationItem(
        id: 'n1',
        category: NotifCategory.tanggapan,
        section: 'HARI INI',
        isUnread: true,
        relatedPostId: 'post_anonim_curhat',
        time: '10m lalu',
        subtitleTag: '#MenfessKampus',
        avatar: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF131A28),
            border: Border.all(color: const Color(0xFF222E42), width: 1),
          ),
          alignment: Alignment.center,
          child: Text(
            'TS',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: GoogleFonts.poppins(fontSize: 13),
                children: [
                  TextSpan(
                    text: 'Anonim #284 ',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  TextSpan(
                    text: 'menanggapi menfess kamu:',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF131A28),
                borderRadius: BorderRadius.circular(8),
                border: const Border(
                  left: BorderSide(color: Color(0xFF38BDF8), width: 2.5),
                ),
              ),
              child: Text(
                '"Haha beneran tadi seru banget bro..."',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFFCBD5E1),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),

      // 2. @vibefeller (Tanggapan - HARI INI)
      NotificationItem(
        id: 'n2',
        category: NotifCategory.tanggapan,
        section: 'HARI INI',
        isUnread: true,
        relatedPostId: 'post_anonim_curhat',
        time: '35m lalu',
        subtitleTag: '❤️ 43 Suka',
        avatar: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF241520),
            border: Border.all(color: const Color(0xFF4A1D2B), width: 1),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.favorite_rounded,
            color: Color(0xFFFB7185),
            size: 20,
          ),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: GoogleFonts.poppins(fontSize: 13),
                children: [
                  TextSpan(
                    text: '@vibefeller dan 42 lainnya ',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  TextSpan(
                    text: 'menyukai curhatanmu di ',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  TextSpan(
                    text: '#Curhat',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '"Kadang capek bgt pura-pura semuanya..."',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),

      // 3. mindcast (Balasan - HARI INI)
      NotificationItem(
        id: 'n3',
        category: NotifCategory.balasan,
        section: 'HARI INI',
        isUnread: false,
        time: '2j lalu',
        subtitleTag: 'Suara Kampus',
        avatar: Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            'MC',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'mindcast',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'membalas polling kamu di Story: "Tetap semangat ya!"',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFFCBD5E1),
                height: 1.35,
              ),
            ),
          ],
        ),
      ),

      // 4. Seseorang (Menfess - HARI INI)
      NotificationItem(
        id: 'n4',
        category: NotifCategory.menfess,
        section: 'HARI INI',
        isUnread: false,
        relatedPostId: 'post_talkfess_sender',
        time: '4j lalu',
        avatar: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF131A28),
            border: Border.all(color: const Color(0xFF222E42), width: 1),
          ),
          alignment: Alignment.center,
          child: Text(
            'MK',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: GoogleFonts.poppins(fontSize: 13),
                children: [
                  TextSpan(
                    text: 'Seseorang ',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  TextSpan(
                    text: 'mengirimkan menfess untukmu di ',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  TextSpan(
                    text: '@FakultasTeknik',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF38BDF8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF131A28),
                borderRadius: BorderRadius.circular(8),
                border: const Border(
                  left: BorderSide(color: Color(0xFF2563EB), width: 2.5),
                ),
              ),
              child: Text(
                '"Beli cilok di gerbang depan tadi jaket abu-abu headset putih... notice dong"',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFFCBD5E1),
                ),
              ),
            ),
          ],
        ),
      ),

      // 5. Sistem Keamanan Talkie (Sistem - KEMARIN)
      NotificationItem(
        id: 'n5',
        category: NotifCategory.sistem,
        section: 'KEMARIN',
        isUnread: false,
        time: 'Kemarin, 17:40',
        subtitleTag: '🔒 Enkripsi Kampus',
        avatar: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF064E3B).withValues(alpha: 0.5),
            border: Border.all(color: const Color(0xFF059669), width: 1),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.verified_user_rounded,
            color: Color(0xFF10B981),
            size: 20,
          ),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Sistem Keamanan Talkie',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF10B981),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              'Ruang obrolan baru telah dibuat. Identitasmu tetap terlindungi 100% dan pesan dienkripsi secara aman.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF94A3B8),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),

      // 6. Polling anonim kamu (Sistem - KEMARIN)
      NotificationItem(
        id: 'n6',
        category: NotifCategory.sistem,
        section: 'KEMARIN',
        isUnread: false,
        time: 'Kemarin, 14:15',
        avatar: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF131A28),
            border: Border.all(color: const Color(0xFF222E42), width: 1),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.bar_chart_rounded,
            color: Color(0xFF60A5FA),
            size: 20,
          ),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Polling anonim kamu: "Ujian semester ini sistem offline/online?" telah selesai dengan 389 suara.',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFFCBD5E1),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<NotificationItem> _getFilteredNotifications() {
    switch (_selectedTabIndex) {
      case 1:
        return _notifications
            .where((n) => n.category == NotifCategory.menfess)
            .toList();
      case 2:
        return _notifications
            .where((n) => n.category == NotifCategory.balasan)
            .toList();
      case 3:
        return _notifications
            .where((n) => n.category == NotifCategory.tanggapan)
            .toList();
      case 4:
        return _notifications
            .where((n) => n.category == NotifCategory.sistem)
            .toList();
      case 0:
      default:
        return _notifications;
    }
  }

  void _onNotificationTap(NotificationItem item) {
    setState(() {
      _readIds.add(item.id);
    });

    if (item.relatedPostId != null) {
      final targetPost =
          MenfessStore.instance.getPostById(item.relatedPostId!) ??
          MenfessStore.instance.posts.firstOrNull;

      if (targetPost != null) {
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                laman_detail_menfess(postId: targetPost.id),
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
            transitionDuration: const Duration(milliseconds: 320),
            reverseTransitionDuration: const Duration(milliseconds: 280),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Belum ada postingan menfess yang dibuat.',
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            backgroundColor: const Color(0xFF1E293B),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredNotifications();
    final todayList = filtered.where((n) => n.section == 'HARI INI').toList();
    final yesterdayList = filtered
        .where((n) => n.section == 'KEMARIN')
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== Top Bar (Back Arrow + Title + Badge) =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                      '5 Baru',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF93C5FD),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ===== Horizontal Category Filter Tabs =====
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                          horizontal: 18,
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

            // ===== Notifications Scrollable List =====
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'Tidak ada notifikasi dalam kategori ini',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        // HARI INI Section
                        if (todayList.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'HARI INI',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF64748B),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                'Terbaru',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...todayList.map((item) => _buildCard(item)),
                        ],

                        // KEMARIN Section
                        if (yesterdayList.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'KEMARIN',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF64748B),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...yesterdayList.map((item) => _buildCard(item)),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(NotificationItem item) {
    final isUnread = item.isUnread && !_readIds.contains(item.id);

    return GestureDetector(
      onTap: () => _onNotificationTap(item),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF1D283C), width: 1.1),
        ),
        child: Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                item.avatar,

                const SizedBox(width: 12),

                // Content & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      item.content,
                      const SizedBox(height: 8),
                      // Time & optional tag
                      Row(
                        children: [
                          Text(
                            item.time,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          if (item.subtitleTag != null) ...[
                            Text(
                              ' • ',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              item.subtitleTag!,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: item.subtitleTag!.contains('Suka')
                                    ? const Color(0xFFFB7185)
                                    : item.subtitleTag!.contains('Enkripsi')
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Top-right Unread Blue Dot Indicator
            if (isUnread)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFF38BDF8),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
