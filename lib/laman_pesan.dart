// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_beranda.dart';
import 'package:talkie/laman_isi_pesan.dart';
import 'package:talkie/laman_profil.dart';
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/services/chat_store.dart';

class laman_pesan extends StatefulWidget {
  final bool showBottomBar;
  final VoidCallback? onBackToBeranda;
  final VoidCallback? onGoToCari;

  const laman_pesan({
    super.key,
    this.showBottomBar = true,
    this.onBackToBeranda,
    this.onGoToCari,
  });

  @override
  State<laman_pesan> createState() => _laman_pesanState();
}

class _laman_pesanState extends State<laman_pesan> {
  int _selectedFilterIndex =
      0; // 0: Semua, 1: Anonim, 2: Teman, 3: Belum Dibaca
  int _selectedNavIndex = 2; // 2: Pesan

  final List<String> _filters = ['Semua', 'Anonim', 'Teman', 'Belum Dibaca'];

  List<ChatRoom> _getFilteredChats() {
    final allChats = ChatStore.instance.chats;
    switch (_selectedFilterIndex) {
      case 1: // Anonim
        return allChats.where((c) => c.isAnonim).toList();
      case 2: // Teman
        return allChats.where((c) => c.isTeman).toList();
      case 3: // Belum Dibaca
        return allChats.where((c) => c.unreadCount > 0).toList();
      case 0: // Semua
      default:
        return allChats;
    }
  }

  void _showNewChatDialog() {
    final nameController = TextEditingController();
    final tagController = TextEditingController(text: 'Curhat');
    final messageController = TextEditingController();
    bool isAnonim = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F1523),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF334155),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.mark_chat_unread_rounded,
                              color: Color(0xFF38BDF8),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Kirim Pesan Baru',
                            style: GoogleFonts.poppins(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // Penerima
                      Text(
                        'Penerima / Alias',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF101725),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF1D283C)),
                        ),
                        child: TextField(
                          controller: nameController,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Contoh: Anonim #512 atau Teman Kampus',
                            hintStyle: GoogleFonts.poppins(
                              color: const Color(0xFF64748B),
                              fontSize: 12.5,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Topik / Tag
                      Text(
                        'Topik / Tag Obrolan',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF101725),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF1D283C)),
                        ),
                        child: TextField(
                          controller: tagController,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Contoh: Curhat, Teknik, Confess',
                            hintStyle: GoogleFonts.poppins(
                              color: const Color(0xFF64748B),
                              fontSize: 12.5,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Anonim Switch
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isAnonim
                                    ? Icons.theater_comedy_rounded
                                    : Icons.person_rounded,
                                size: 18,
                                color: const Color(0xFF38BDF8),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isAnonim
                                    ? 'Kirim sbg Anonim'
                                    : 'Kirim sbg Teman',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: isAnonim,
                            activeThumbColor: const Color(0xFF38BDF8),
                            activeTrackColor: const Color(0xFF1E3A8A),
                            inactiveThumbColor: const Color(0xFF94A3B8),
                            inactiveTrackColor: const Color(0xFF1E293B),
                            onChanged: (val) {
                              setModalState(() {
                                isAnonim = val;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Pesan
                      Text(
                        'Isi Pesan',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 90,
                        decoration: BoxDecoration(
                          color: const Color(0xFF101725),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF1D283C)),
                        ),
                        child: TextField(
                          controller: messageController,
                          maxLines: 4,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Tulis pesan pertama kamu di sini...',
                            hintStyle: GoogleFonts.poppins(
                              color: const Color(0xFF64748B),
                              fontSize: 12.5,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Submit button
                      GestureDetector(
                        onTap: () {
                          final msgText = messageController.text.trim();
                          if (msgText.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Harap isi pesan terlebih dahulu!',
                                  style: GoogleFonts.poppins(fontSize: 12.5),
                                ),
                                backgroundColor: const Color(0xFFEF4444),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }

                          String alias = nameController.text.trim();
                          if (alias.isEmpty) {
                            alias = isAnonim
                                ? 'Anonim #${DateTime.now().millisecondsSinceEpoch % 1000}'
                                : 'Teman Baru';
                          }
                          String tag = tagController.text.trim();
                          if (tag.isEmpty) {
                            tag = isAnonim ? 'Curhat' : 'Teman';
                          }

                          final newChat = ChatStore.instance.createChat(
                            name: alias,
                            tag: tag,
                            initialMessage: msgText,
                            isAnonim: isAnonim,
                            isTeman: !isAnonim,
                          );

                          Navigator.pop(ctx);

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => laman_isi_pesan(
                                chatId: newChat.id,
                                name: newChat.name,
                                tag: newChat.tag,
                                avatarText: newChat.avatarText,
                              ),
                            ),
                          );
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Kirim Pesan',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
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
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ChatStore.instance,
      builder: (context, _) {
        final filteredChats = _getFilteredChats();

        return Scaffold(
          backgroundColor: const Color(0xFF080C14),
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== Header Row: "Pesan" + Badge + "+ Pesan Baru" Button =====
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                      child: Row(
                        children: [
                          Text(
                            'Pesan',
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF131D33),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF1E2D4A),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              ChatStore.instance.totalUnread > 0
                                  ? '${ChatStore.instance.totalUnread} Baru'
                                  : '${ChatStore.instance.chats.length} Obrolan',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF38BDF8),
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _showNewChatDialog,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF2563EB),
                                    Color(0xFF38BDF8),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2563EB)
                                        .withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.edit_note_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Pesan Baru',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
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

                    // ===== Filter Tabs Bar (Semua, Anonim, Teman, Belum Dibaca) =====
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: List.generate(_filters.length, (index) {
                          final isSelected = _selectedFilterIndex == index;
                          final title = _filters[index];

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedFilterIndex = index;
                                });
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFF131A28),
                                  borderRadius: BorderRadius.circular(22),
                                  border: isSelected
                                      ? null
                                      : Border.all(
                                          color: const Color(0xFF222E42),
                                          width: 1,
                                        ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (title == 'Anonim') ...[
                                      const Icon(
                                        Icons.theater_comedy_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Text(
                                      title,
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
                                    if (title == 'Belum Dibaca') ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF38BDF8),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ===== "AKTIF SEKARANG" Subheader =====
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'AKTIF SEKARANG',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // ===== Chat Messages List =====
                    if (filteredChats.isEmpty)
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF131A28),
                                  border: Border.all(
                                    color: const Color(0xFF1E293B),
                                    width: 1.2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 30,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Belum Ada Pesan',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 40,
                                ),
                                child: Text(
                                  'Pesan dan obrolan anonim kamu akan muncul di sini setelah kamu mengirim atau menerima pesan.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              GestureDetector(
                                onTap: _showNewChatDialog,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF2563EB),
                                        Color(0xFF38BDF8),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.add_comment_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Mulai Pesan Baru',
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
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            bottom: 80,
                          ),
                          itemCount: filteredChats.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final chat = filteredChats[index];
                            return _buildChatTile(chat);
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          bottomNavigationBar: widget.showBottomBar
              ? _buildBottomNavigationBar()
              : null,
        );
      },
    );
  }

  // Individual Chat Item Tile
  Widget _buildChatTile(ChatRoom chat) {
    final hasUnread = chat.unreadCount > 0;
    final hasTag = chat.tag.isNotEmpty;
    final hasDoubleCheck = chat.messages.isNotEmpty && chat.messages.last.isMe;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => laman_isi_pesan(
              chatId: chat.id,
              name: chat.name,
              tag: chat.tag.isNotEmpty ? chat.tag : 'Anonim',
              avatarText: chat.avatarText,
              status: chat.status,
            ),
          ),
        );
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar with optional badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: chat.avatarColor,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    chat.avatarText,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                // Megaphone badge
                if (chat.hasMegaphone)
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2563EB),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.campaign_rounded,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                // Online green dot
                if (chat.hasOnlineDot)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF0F1523),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(width: 12),

            // Name, Tag, Message & Timestamp
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row: Name + Tag + Time
                  Row(
                    children: [
                      Text(
                        chat.name,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (hasTag) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF162032),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFF223048),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            chat.tag,
                            style: GoogleFonts.poppins(
                              color: chat.tagColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      Text(
                        chat.lastTime,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF64748B),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // Message preview + Unread Count
                  Row(
                    children: [
                      if (hasDoubleCheck) ...[
                        const Icon(
                          Icons.done_all_rounded,
                          size: 14,
                          color: Color(0xFF38BDF8),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          chat.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: hasUnread
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFF64748B),
                            fontSize: 12,
                            fontWeight: hasUnread
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2563EB),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${chat.unreadCount}',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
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
                  onTap: _showNewChatDialog,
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
