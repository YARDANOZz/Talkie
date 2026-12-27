import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/menfess_store.dart';

const String repostPrivacyOnlyMe = 'only_me';
const String repostPrivacyFriends = 'friends';
const String repostPrivacyEveryone = 'everyone';

String repostPrivacyLabel(String? privacy) {
  switch (privacy) {
    case repostPrivacyOnlyMe:
      return 'Hanya Saya';
    case repostPrivacyFriends:
      return 'Teman';
    default:
      return 'Semua Orang';
  }
}

String repostPrivacyDescription(String privacy) {
  switch (privacy) {
    case repostPrivacyOnlyMe:
      return 'Hanya kamu yang dapat melihat aktivitas repost ini.';
    case repostPrivacyFriends:
      return 'Kamu dan teman (saling mengikuti) dapat melihat aktivitas repost ini.';
    default:
      return 'Semua pengguna dapat melihat aktivitas repost ini.';
  }
}

void _showFeedback(ScaffoldMessengerState? messenger, String message) {
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ),
  );
}

Future<void> showRepostPrivacySheet(BuildContext context, MenfessPost post) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RepostPrivacySheet(post: post),
  );
}

class _RepostPrivacySheet extends StatefulWidget {
  final MenfessPost post;

  const _RepostPrivacySheet({required this.post});

  @override
  State<_RepostPrivacySheet> createState() => _RepostPrivacySheetState();
}

class _RepostPrivacySheetState extends State<_RepostPrivacySheet> {
  late String _selected;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final latest = MenfessStore.instance.getPostById(widget.post.id) ?? widget.post;
    _selected = latest.repostPrivacy ?? repostPrivacyEveryone;
  }

  Future<void> _submit() async {
    if (_busy) return;
    final latest = MenfessStore.instance.getPostById(widget.post.id) ?? widget.post;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = true);

    if (!latest.isReposted) {
      final result = await MenfessStore.instance.repostPost(
        latest.id,
        privacy: _selected,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (result.success) {
        Navigator.of(context).pop();
        _showFeedback(
          messenger,
          'Postingan berhasil direpost (${repostPrivacyLabel(_selected)}).',
        );
      } else {
        _showFeedback(
          messenger,
          result.errorMessage ?? 'Gagal merepost postingan.',
        );
      }
      return;
    }

    final currentPrivacy = latest.repostPrivacy ?? repostPrivacyEveryone;
    if (currentPrivacy == _selected) {
      setState(() => _busy = false);
      Navigator.of(context).pop();
      return;
    }

    final result = await MenfessStore.instance.updateRepostPrivacy(
      latest.id,
      _selected,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.success) {
      Navigator.of(context).pop();
      _showFeedback(messenger, 'Privasi repost berhasil diperbarui.');
    } else {
      _showFeedback(
        messenger,
        result.errorMessage ?? 'Gagal memperbarui privasi repost.',
      );
    }
  }

  Future<void> _unrepost() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = true);
    final result = await MenfessStore.instance.unrepostPost(widget.post.id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.success) {
      Navigator.of(context).pop();
      _showFeedback(messenger, 'Repost dibatalkan.');
    } else {
      _showFeedback(messenger, result.errorMessage ?? 'Gagal membatalkan repost.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = MenfessStore.instance.getPostById(widget.post.id) ?? widget.post;
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.repeat_rounded, color: Color(0xFF10B981)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    post.isReposted ? 'Pengaturan Repost' : 'Repost Postingan',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Privasi hanya berlaku pada aktivitas repost ini. Postingan asli tetap mengikuti visibilitas aslinya.',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                height: 1.4,
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 14),
            for (final option in const [
              repostPrivacyOnlyMe,
              repostPrivacyFriends,
              repostPrivacyEveryone,
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: _busy
                      ? null
                      : () => setState(() => _selected = option),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131F37),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selected == option
                            ? const Color(0xFF10B981)
                            : const Color(0xFF26354D),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _selected == option
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 20,
                          color: _selected == option
                              ? const Color(0xFF10B981)
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                repostPrivacyLabel(option),
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                repostPrivacyDescription(option),
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  height: 1.35,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        post.isReposted
                            ? 'Simpan Privasi'
                            : 'Repost (${repostPrivacyLabel(_selected)})',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            if (post.isReposted) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _busy ? null : _unrepost,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                    side: const BorderSide(color: Color(0xFF7F1D1D)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Batalkan Repost',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<bool> deletePostWithFeedback(
  BuildContext context,
  MenfessPost post,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFF0F1523),
      title: Text(
        'Hapus Postingan?',
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      content: Text(
        'Postingan beserta komentar dan aktivitas repost terkait akan dihapus.',
        style: GoogleFonts.poppins(
          fontSize: 12.5,
          height: 1.4,
          color: const Color(0xFF94A3B8),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            'Batal',
            style: GoogleFonts.poppins(color: const Color(0xFF94A3B8)),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            'Hapus',
            style: GoogleFonts.poppins(
              color: const Color(0xFFEF4444),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;

  final result = await MenfessStore.instance.deletePost(post.id);
  _showFeedback(
    messenger,
    result.success
        ? 'Postingan berhasil dihapus.'
        : (result.errorMessage ?? 'Gagal menghapus postingan.'),
  );
  return result.success;
}

Widget buildPostMenuButton(
  BuildContext context,
  MenfessPost post, {
  VoidCallback? onDeleted,
}) {
  if (!post.isOwner) return const SizedBox.shrink();
  return PopupMenuButton<String>(
    tooltip: 'Opsi postingan',
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
    color: const Color(0xFF131F37),
    icon: const Icon(
      Icons.more_horiz_rounded,
      size: 20,
      color: Color(0xFF94A3B8),
    ),
    onSelected: (value) async {
      if (value != 'delete') return;
      final deleted = await deletePostWithFeedback(context, post);
      if (deleted) onDeleted?.call();
    },
    itemBuilder: (_) => [
      PopupMenuItem<String>(
        value: 'delete',
        child: Row(
          children: [
            const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(width: 8),
            Text(
              'Hapus Postingan',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

Future<void> _editComment(
  BuildContext context, {
  required String postId,
  required MenfessComment comment,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final controller = TextEditingController(text: comment.text);
  final newText = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFF0F1523),
      title: Text(
        'Edit Komentar',
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: 4,
        style: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Tulis komentar...',
          hintStyle: GoogleFonts.poppins(color: const Color(0xFF64748B)),
          filled: true,
          fillColor: const Color(0xFF131F37),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF26354D)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF26354D)),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(
            'Batal',
            style: GoogleFonts.poppins(color: const Color(0xFF94A3B8)),
          ),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(controller.text.trim()),
          child: Text(
            'Simpan',
            style: GoogleFonts.poppins(
              color: const Color(0xFF38BDF8),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
  controller.dispose();
  if (newText == null || newText.isEmpty) return;

  final result = await MenfessStore.instance.updateComment(
    postId,
    comment.id,
    newText,
  );
  _showFeedback(
    messenger,
    result.success
        ? 'Komentar berhasil diperbarui.'
        : (result.errorMessage ?? 'Gagal memperbarui komentar.'),
  );
}

Future<void> _deleteComment(
  BuildContext context, {
  required String postId,
  required MenfessComment comment,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final hasReplies = comment.replies.isNotEmpty;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFF0F1523),
      title: Text(
        'Hapus Komentar?',
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      content: Text(
        hasReplies
            ? 'Komentar ini beserta semua balasannya akan dihapus.'
            : 'Komentar ini akan dihapus permanen.',
        style: GoogleFonts.poppins(
          fontSize: 12.5,
          height: 1.4,
          color: const Color(0xFF94A3B8),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            'Batal',
            style: GoogleFonts.poppins(color: const Color(0xFF94A3B8)),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            'Hapus',
            style: GoogleFonts.poppins(
              color: const Color(0xFFEF4444),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  final result = await MenfessStore.instance.deleteComment(postId, comment.id);
  _showFeedback(
    messenger,
    result.success
        ? 'Komentar berhasil dihapus.'
        : (result.errorMessage ?? 'Gagal menghapus komentar.'),
  );
}

Widget buildCommentMenuButton(
  BuildContext context, {
  required String postId,
  required MenfessComment comment,
}) {
  if (!comment.isOwner) return const SizedBox.shrink();
  return PopupMenuButton<String>(
    tooltip: 'Opsi komentar',
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
    color: const Color(0xFF131F37),
    icon: const Icon(
      Icons.more_horiz_rounded,
      size: 18,
      color: Color(0xFF94A3B8),
    ),
    onSelected: (value) async {
      if (value == 'edit') {
        await _editComment(context, postId: postId, comment: comment);
      } else if (value == 'delete') {
        await _deleteComment(context, postId: postId, comment: comment);
      }
    },
    itemBuilder: (_) => [
      PopupMenuItem<String>(
        value: 'edit',
        child: Row(
          children: [
            const Icon(
              Icons.edit_outlined,
              size: 18,
              color: Color(0xFF38BDF8),
            ),
            const SizedBox(width: 8),
            Text(
              'Edit Komentar',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      PopupMenuItem<String>(
        value: 'delete',
        child: Row(
          children: [
            const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(width: 8),
            Text(
              'Hapus Komentar',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
