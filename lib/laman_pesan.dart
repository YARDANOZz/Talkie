// ignore_for_file: camel_case_types

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_beranda.dart';
import 'package:talkie/laman_isi_pesan.dart';
import 'package:talkie/laman_profil.dart';
import 'package:talkie/laman_profil_user.dart';
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/services/chat_store.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/widgets/user_avatar.dart';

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
  List<TalkieRemoteUser> _remoteUsers = [];

  @override
  void initState() {
    super.initState();
    unawaited(_loadUsersAndChats());
  }

  Future<void> _loadUsersAndChats() async {
    await ChatStore.instance.fetchFromServer();
    final users = await DatabaseApiService.instance.fetchUsers(
      excludeEmail: UserSession.instance.email,
    );
    if (!mounted) return;
    setState(() => _remoteUsers = users);
  }

  Future<void> _showGreetPickerAndChat(TalkieRemoteUser user) async {
    final greetings = [
      '👋 Hai ${user.effectiveName}! Salam kenal!',
      '👋 Halo! Lagi santai?',
      '☕ Boleh kenalan & ngobrol?',
      '💬 Hai, sesama ${user.campusShortName} nih!',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1523),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    UserAvatar(
                      avatarUrl: user.avatarUrl,
                      initials: user.initials,
                      size: 46,
                      fontSize: 15,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sapa ${user.effectiveName}',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${user.effectiveHandle} • ${user.campusShortName}',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF64748B),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => laman_profil_user(
                              userEmail: user.email,
                              initialUser: user,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'Profil',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF38BDF8),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Pilih sapaan cepat untuk memulai chat:',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                ...greetings.map(
                  (msg) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GestureDetector(
                      onTap: () async {
                        Navigator.pop(ctx);
                        await _sendGreetingAndOpen(user, message: msg);
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF131D33),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF223048)),
                        ),
                        child: Text(
                          msg,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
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

  Future<void> _sendGreetingAndOpen(
    TalkieRemoteUser user, {
    required String message,
  }) async {
    final requestEmail = UserSession.instance.email;
    final requestUid = UserSession.instance.firebaseUid;
    final result = await ChatStore.instance.greetAndOpenChat(
      recipientEmail: user.email,
      message: message,
      sendGreeting: true,
    );
    if (!mounted ||
        UserSession.instance.email != requestEmail ||
        UserSession.instance.firebaseUid != requestUid) {
      return;
    }
    final room = result.room;
    if (result.success && room != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => laman_isi_pesan(
            chatId: room.id,
            peerEmail: user.email,
            name: room.name,
            tag: room.tag,
            status: room.status,
            avatarText: room.avatarText,
            avatarUrl: user.avatarUrl,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          content: Text(
            result.errorMessage ?? 'Gagal membuka obrolan.',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
        ),
      );
    }
  }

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
    String? selectedRecipientEmail;
    List<TalkieRemoteUser> remoteUsers = [];
    bool loadedUsers = false;
    bool isSubmittingNewChat = false;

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
            if (!loadedUsers) {
              loadedUsers = true;
              DatabaseApiService.instance
                  .fetchUsers(excludeEmail: UserSession.instance.email)
                  .then((users) {
                if (ctx.mounted) {
                  setModalState(() => remoteUsers = users);
                }
              });
            }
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
                        'Penerima / Tujuan Pesan',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      if (remoteUsers.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(
                                    'Terbuka (Semua User)',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                  selected: selectedRecipientEmail == null,
                                  selectedColor: const Color(0xFF2563EB),
                                  backgroundColor: const Color(0xFF101725),
                                  onSelected: (_) {
                                    setModalState(() {
                                      selectedRecipientEmail = null;
                                    });
                                  },
                                ),
                              ),
                              ...remoteUsers.map((u) {
                                final isSelected =
                                    selectedRecipientEmail == u.email;
                                final label =
                                    u.handle ?? u.displayName ?? u.email;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(
                                      '$label (${u.campusShortName})',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                    selected: isSelected,
                                    selectedColor: const Color(0xFF2563EB),
                                    backgroundColor: const Color(0xFF101725),
                                    onSelected: (_) {
                                      setModalState(() {
                                        selectedRecipientEmail = u.email;
                                        nameController.text =
                                            u.displayName ?? u.email.split('@').first;
                                      });
                                    },
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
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
                        onTap: isSubmittingNewChat
                            ? null
                            : () async {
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
                          if (isSubmittingNewChat) return;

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

                          // Cocokkan otomatis nama/handle yang diketik dengan akun Talkie yang ada
                          var matchedUser = selectedRecipientEmail == null
                              ? null
                              : remoteUsers
                                    .where(
                                      (u) => u.email == selectedRecipientEmail,
                                    )
                                    .firstOrNull;

                          if (matchedUser == null && alias.isNotEmpty) {
                            final lowerAlias = alias.toLowerCase();
                            matchedUser = remoteUsers.where((u) {
                              return u.effectiveName.toLowerCase() ==
                                      lowerAlias ||
                                  u.effectiveHandle.toLowerCase() ==
                                      '@${lowerAlias.replaceFirst(RegExp(r'^@+'), '')}';
                            }).firstOrNull;
                            if (matchedUser != null) {
                              selectedRecipientEmail = matchedUser.email;
                            }
                          }

                          setModalState(() {
                            isSubmittingNewChat = true;
                          });
                          final navigator = Navigator.of(this.context);
                          final newChatResult = await ChatStore.instance
                              .createOrOpenChat(
                                name: alias,
                                tag: tag,
                                initialMessage: msgText,
                                recipientEmail: selectedRecipientEmail,
                                recipientAvatarUrl: matchedUser?.avatarUrl,
                                isAnonim: isAnonim,
                                isTeman: !isAnonim,
                              );
                          if (!mounted) return;
                          final newChat = newChatResult.room;
                          if (!newChatResult.success || newChat == null) {
                            if (ctx.mounted) {
                              setModalState(() {
                                isSubmittingNewChat = false;
                              });
                            }
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFFEF4444),
                                content: Text(
                                  newChatResult.errorMessage ??
                                      'Gagal membuat obrolan. Periksa koneksi lalu coba lagi.',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                  ),
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }

                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }

                          if (!mounted) return;
                          navigator.push(
                            MaterialPageRoute(
                              builder: (context) => laman_isi_pesan(
                                chatId: newChat.id,
                                peerEmail:
                                    newChat.peerEmail ?? selectedRecipientEmail,
                                name: newChat.name,
                                tag: newChat.tag,
                                avatarText: newChat.avatarText,
                                avatarUrl: newChat.avatarUrl,
                              ),
                            ),
                          );
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isSubmittingNewChat
                                  ? const [Color(0xFF334155), Color(0xFF475569)]
                                  : const [
                                      Color(0xFF2563EB),
                                      Color(0xFF38BDF8),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isSubmittingNewChat)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              const SizedBox(width: 8),
                              Text(
                                isSubmittingNewChat
                                    ? 'Mengirim...'
                                    : 'Kirim Pesan',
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

                    const SizedBox(height: 16),

                    // ===== TikTok-style Horizontal "AKUN & TEMAN" Strip =====
                    if (_remoteUsers.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'AKUN & TEMAN',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                                letterSpacing: 0.8,
                              ),
                            ),
                            Text(
                              'Ketuk untuk profil / sapa',
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 98,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _remoteUsers.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 14),
                          itemBuilder: (context, index) {
                            final u = _remoteUsers[index];
                            final existingRoom =
                                ChatStore.instance.findExistingChat(
                                  peerEmail: u.email,
                                  name: u.effectiveName,
                                );
                            return GestureDetector(
                              onTap: () {
                                if (existingRoom != null) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => laman_isi_pesan(
                                        chatId: existingRoom.id,
                                        peerEmail: u.email,
                                        name: existingRoom.name,
                                        tag: existingRoom.tag,
                                        status: existingRoom.status,
                                        avatarText: existingRoom.avatarText,
                                        avatarUrl:
                                            existingRoom.avatarUrl ?? u.avatarUrl,
                                      ),
                                    ),
                                  );
                                } else {
                                  _showGreetPickerAndChat(u);
                                }
                              },
                              behavior: HitTestBehavior.opaque,
                              child: SizedBox(
                                width: 70,
                                child: Column(
                                  children: [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        UserAvatar(
                                          avatarUrl: u.avatarUrl,
                                          initials: u.initials,
                                          size: 52,
                                          fontSize: 16,
                                          border: Border.all(
                                            color: u.isFriend
                                                ? const Color(0xFF10B981)
                                                : const Color(0xFF38BDF8),
                                            width: 2,
                                          ),
                                        ),
                                        Positioned(
                                          bottom: -2,
                                          right: -2,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: u.isFriend
                                                  ? const Color(0xFF059669)
                                                  : const Color(0xFF2563EB),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              u.isFriend ? 'Teman' : '👋',
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      u.effectiveName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      u.campusShortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFF64748B),
                                        fontSize: 9.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    // ===== "OBROLAN & SAPA" Subheader =====
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'OBROLAN & SAPA',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // ===== Chat List + TikTok-style "Sapa" User Suggestions =====
                    Expanded(
                      child: RefreshIndicator(
                        color: const Color(0xFF38BDF8),
                        backgroundColor: const Color(0xFF0F1523),
                        onRefresh: _loadUsersAndChats,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            bottom: 80,
                          ),
                          children: [
                            if (filteredChats.isEmpty && _remoteUsers.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 56),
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
                                        horizontal: 32,
                                      ),
                                      child: Text(
                                        'Pesan kamu akan muncul di sini setelah menyapa atau mengirim pesan.',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12.5,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            for (final chat in filteredChats) ...[
                              _buildChatTile(chat),
                              const SizedBox(height: 10),
                            ],
                            if (_remoteUsers.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                'SAPA PENGGUNA TALKIE',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF64748B),
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 10),
                              for (final user in _remoteUsers) ...[
                                _buildGreetUserRow(user),
                                const SizedBox(height: 10),
                              ],
                            ],
                          ],
                        ),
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

  Widget _buildGreetUserRow(TalkieRemoteUser user) {
    final existingRoom = ChatStore.instance.findExistingChat(
      peerEmail: user.email,
      name: user.effectiveName,
    );
    final relationBadge = switch (user.followStatus) {
      'friends' => 'Teman',
      'follow_back' => 'Mengikuti kamu',
      'following' => 'Diikuti',
      _ => user.campusShortName,
    };

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => laman_profil_user(
              userEmail: user.email,
              initialUser: user,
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
          border: Border.all(color: const Color(0xFF1D283C), width: 1.1),
        ),
        child: Row(
          children: [
            UserAvatar(
              avatarUrl: user.avatarUrl,
              initials: user.initials,
              size: 46,
              fontSize: 15,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          user.effectiveName,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: user.isFriend
                              ? const Color(0xFF064E3B)
                              : const Color(0xFF162032),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          relationBadge,
                          style: GoogleFonts.poppins(
                            color: user.isFriend
                                ? const Color(0xFF34D399)
                                : const Color(0xFF38BDF8),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${user.effectiveHandle} • ${user.roleLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF64748B),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                if (existingRoom != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => laman_isi_pesan(
                        chatId: existingRoom.id,
                        peerEmail: user.email,
                        name: existingRoom.name,
                        tag: existingRoom.tag,
                        status: existingRoom.status,
                        avatarText: existingRoom.avatarText,
                        avatarUrl: existingRoom.avatarUrl ?? user.avatarUrl,
                      ),
                    ),
                  );
                } else {
                  _showGreetPickerAndChat(user);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: existingRoom != null
                      ? null
                      : const LinearGradient(
                          colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                        ),
                  color: existingRoom != null ? const Color(0xFF131D33) : null,
                  border: existingRoom != null
                      ? Border.all(color: const Color(0xFF38BDF8))
                      : null,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  existingRoom != null ? 'Lanjut 💬' : 'Sapa 👋',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Individual Chat Item Tile
  Widget _buildChatListStatusIcon(MessageDeliveryStatus status) {
    switch (status) {
      case MessageDeliveryStatus.read:
        return const Icon(
          Icons.done_all_rounded,
          size: 14,
          color: Color(0xFF38BDF8),
        );
      case MessageDeliveryStatus.delivered:
        return const Icon(
          Icons.done_all_rounded,
          size: 14,
          color: Color(0xFF9CA3AF),
        );
      case MessageDeliveryStatus.sent:
        return const Icon(
          Icons.done_rounded,
          size: 14,
          color: Color(0xFF9CA3AF),
        );
    }
  }

  Widget _buildChatTile(ChatRoom chat) {
    final hasUnread = chat.unreadCount > 0;
    final hasTag = chat.tag.isNotEmpty;
    final hasOutgoingStatus = chat.messages.isNotEmpty && chat.messages.last.isMe;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => laman_isi_pesan(
              chatId: chat.id,
              peerEmail: chat.peerEmail,
              name: chat.name,
              tag: chat.tag.isNotEmpty ? chat.tag : 'Anonim',
              avatarText: chat.avatarText,
              avatarUrl: chat.avatarUrl,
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
                UserAvatar(
                  avatarUrl: chat.avatarUrl,
                  initials: chat.avatarText,
                  size: 46,
                  fontSize: 15,
                  backgroundColor: chat.avatarColor,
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
                      if (hasOutgoingStatus) ...[
                        _buildChatListStatusIcon(chat.messages.last.deliveryStatus),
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
