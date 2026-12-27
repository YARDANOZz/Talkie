// ignore_for_file: camel_case_types

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:talkie/laman_profil_user.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/widgets/content_actions.dart';
import 'package:talkie/widgets/menfess_video_player.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_detail_menfess extends StatefulWidget {
  final String postId;

  const laman_detail_menfess({super.key, required this.postId});

  @override
  State<laman_detail_menfess> createState() => _laman_detail_menfessState();
}

class _laman_detail_menfessState extends State<laman_detail_menfess> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  // TikTok reply system state
  MenfessComment? _replyingToComment;
  String? _replyingToAuthor;
  final Set<String> _collapsedParentCommentIds = {};

  // Emoji picker state
  bool _showEmojiPicker = false;
  int _selectedEmojiCategory = 0;

  // Location state
  bool _isFetchingLocation = false;
  final TextEditingController _mapSearchController = TextEditingController();
  bool _isSearchingMap = false;

  // Comment image attachment state
  String? _selectedCommentImagePath;
  Timer? _postPollTimer;
  bool _isLoadingPost = true;
  bool _isSubmittingComment = false;

  @override
  void initState() {
    super.initState();
    _isLoadingPost = MenfessStore.instance.getPostById(widget.postId) == null;
    unawaited(_loadInitialPost());
    _postPollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(MenfessStore.instance.fetchSinglePost(widget.postId));
    });
  }

  Future<void> _loadInitialPost() async {
    await MenfessStore.instance.fetchSinglePost(widget.postId);
    if (!mounted) return;
    if (_isLoadingPost) {
      setState(() => _isLoadingPost = false);
    }
  }

  void _showMutationError(String? message) {
    if (!mounted) return;
    final text = message?.trim();
    if (text != null && text.contains('masih diproses')) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFEF4444),
        content: Text(
          text != null && text.isNotEmpty
              ? text
              : 'Permintaan gagal. Periksa koneksi lalu coba lagi.',
          style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white),
        ),
      ),
    );
  }

  Future<void> _handleToggleLike(MenfessPost post) async {
    final result = await MenfessStore.instance.toggleLike(post.id);
    if (!result.success) _showMutationError(result.errorMessage);
  }

  Future<void> _handleToggleSave(MenfessPost post) async {
    final result = await MenfessStore.instance.toggleSave(post.id);
    if (!result.success) _showMutationError(result.errorMessage);
  }

  Future<void> _handleCommentLike(MenfessPost post, String commentId) async {
    final result = await MenfessStore.instance.toggleCommentLike(
      post.id,
      commentId,
    );
    if (!result.success) _showMutationError(result.errorMessage);
  }

  Future<void> _handleReplyLike(
    MenfessPost post,
    String parentCommentId,
    String replyId,
  ) async {
    final result = await MenfessStore.instance.toggleReplyLike(
      post.id,
      parentCommentId,
      replyId,
    );
    if (!result.success) _showMutationError(result.errorMessage);
  }

  static const List<Map<String, dynamic>> _emojiCategories = [
    {
      'name': 'Populer',
      'icon': Icons.local_fire_department_rounded,
      'emojis': [
        '😂',
        '😭',
        '🥺',
        '😍',
        '💀',
        '🤣',
        '🔥',
        '✨',
        '❤️',
        '👍',
        '🙏',
        '👀',
        '🥰',
        '😎',
        '🤔',
        '🙌',
        '🎉',
        '💯',
        '😴',
        '🫡',
        '🫣',
        '🫠',
        '🫶',
        '💔',
        '👏',
        '🤡',
        '🤦‍♂️',
        '🤦‍♀️',
        '🙈',
        '🙊',
        '🐵',
        '✌️',
        '🤤',
        '😋',
        '🥳',
        '🤩',
        '😏',
        '🙄',
        '😬',
        '🤐',
      ],
    },
    {
      'name': 'Wajah',
      'icon': Icons.sentiment_satisfied_alt_rounded,
      'emojis': [
        '😀',
        '😃',
        '😄',
        '😁',
        '😆',
        '😅',
        '😂',
        '🤣',
        '🥲',
        '🥹',
        '☺️',
        '😊',
        '😇',
        '🙂',
        '🙃',
        '😉',
        '😌',
        '😍',
        '🥰',
        '😘',
        '😗',
        '😙',
        '😚',
        '😋',
        '😛',
        '😝',
        '😜',
        '🤪',
        '🤨',
        '🧐',
        '🤓',
        '😎',
        '🥸',
        '🤩',
        '🥳',
        '😏',
        '😒',
        '😞',
        '😔',
        '😟',
        '😕',
        '🙁',
        '☹️',
        '😣',
        '😖',
        '😫',
        '😩',
        '🥺',
        '😢',
        '😭',
        '😮‍💨',
        '😤',
        '😠',
        '😡',
        '🤬',
        '🤯',
        '😳',
        '🥵',
        '🥶',
        '😱',
        '😨',
        '😰',
        '😥',
        '😓',
        '🫣',
        '🫡',
        '🤔',
        '🤫',
        '🫠',
        '🤥',
        '😶',
        '😶‍🌫️',
        '😐',
        '😑',
        '😬',
        '🫨',
        '🙄',
        '😯',
        '😦',
        '😧',
        '😮',
        '😲',
        '🥱',
        '😴',
        '🤤',
        '😪',
        '😵',
        '😵‍💫',
        '🤐',
        '🥴',
        '🤢',
        '🤮',
        '🤧',
        '😷',
        '🤒',
        '🤕',
        '🤑',
        '🤠',
        '😈',
        '👿',
        '👹',
        '👺',
        '🤡',
        '💩',
      ],
    },
    {
      'name': 'Gestur & Hati',
      'icon': Icons.favorite_rounded,
      'emojis': [
        '❤️',
        '🧡',
        '💛',
        '💚',
        '💙',
        '💜',
        '🖤',
        '🤍',
        '🤎',
        '💔',
        '❤️‍🔥',
        '❤️‍🩹',
        '❣️',
        '💕',
        '💞',
        '💓',
        '💗',
        '💖',
        '💘',
        '💝',
        '💟',
        '💌',
        '🫶',
        '👍',
        '👎',
        '👊',
        '✊',
        '🤛',
        '🤜',
        '👏',
        '🙌',
        '👐',
        '🤲',
        '🤝',
        '🙏',
        '✌️',
        '🤞',
        '🫰',
        '🤟',
        '🤘',
        '👌',
        '🤌',
        '🤏',
        '👈',
        '👉',
        '👆',
        '👇',
        '☝️',
        '✋',
        '🤚',
        '🖐️',
        '🖖',
        '👋',
        '🤙',
        '💪',
        '✍️',
        '👀',
        '👁️',
        '🧠',
        '🫀',
        '💋',
        '👄',
        '👅',
        '🫂',
      ],
    },
    {
      'name': 'Simbol',
      'icon': Icons.auto_awesome_rounded,
      'emojis': [
        '🔥',
        '✨',
        '⭐',
        '🌟',
        '💫',
        '💥',
        '💯',
        '💢',
        '💬',
        '💭',
        '🗯️',
        '💤',
        '⚡',
        '🌈',
        '☀️',
        '🌙',
        '☁️',
        '❄️',
        '💧',
        '🌊',
        '🫧',
        '🎉',
        '🎊',
        '🎈',
        '🎁',
        '🏆',
        '🥇',
        '🎯',
        '🎲',
        '🎮',
        '🎵',
        '🎶',
        '🎤',
        '🎧',
        '📱',
        '💻',
        '💡',
        '💣',
        '💰',
        '💵',
        '💸',
        '💳',
        '💎',
        '🔑',
        '🔒',
        '🔓',
        '🔔',
        '🔕',
        '📢',
        '📣',
        '🚀',
        '✈️',
        '🚨',
        '⚠️',
        '✅',
        '❌',
      ],
    },
    {
      'name': 'Makanan & Hewan',
      'icon': Icons.fastfood_rounded,
      'emojis': [
        '☕',
        '🧋',
        '🍵',
        '🍕',
        '🍔',
        '🍟',
        '🌭',
        '🍿',
        '🍜',
        '🍣',
        '🍦',
        '🍩',
        '🍰',
        '🍫',
        '🍬',
        '🍭',
        '🍺',
        '🍻',
        '🥂',
        '🍷',
        '🍎',
        '🍓',
        '🥑',
        '🍉',
        '🐶',
        '🐱',
        '🐭',
        '🐹',
        '🐰',
        '🦊',
        '🐻',
        '🐼',
        '🐨',
        '🐯',
        '🦁',
        '🐮',
        '🐷',
        '🐸',
        '🐵',
        '🐔',
        '🐧',
        '🐦',
        '🐤',
        '🦆',
        '🦅',
        '🦉',
        '🦇',
        '🦋',
      ],
    },
  ];

  @override
  void dispose() {
    _postPollTimer?.cancel();
    _commentController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _mapSearchController.dispose();
    super.dispose();
  }

  Future<void> _pickCommentImage() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final fileName = image.name.toLowerCase();
      String ext = '';
      if (fileName.contains('.')) {
        ext = fileName.split('.').last.toLowerCase();
      } else if (image.path.contains('.')) {
        ext = image.path.split('.').last.toLowerCase();
      }

      final mime = image.mimeType?.toLowerCase() ?? '';
      const allowedExtensions = ['png', 'jpg', 'jpeg'];
      const allowedMimes = ['image/png', 'image/jpeg', 'image/jpg'];
      final isAllowed =
          allowedExtensions.contains(ext) ||
          allowedMimes.contains(mime) ||
          (ext.isEmpty &&
              mime.isEmpty &&
              (image.name.isNotEmpty || image.path.isNotEmpty));

      if (!isAllowed) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: const Color(0xFF0F1523),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFEF4444),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Format Tidak Didukung',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              content: Text(
                'Hanya file gambar dengan format .PNG, .JPG, dan .JPEG yang diperbolehkan.',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Mengerti',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF38BDF8),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return;
      }

      setState(() {
        _selectedCommentImagePath = image.path;
        _showEmojiPicker = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal memilih gambar: $e',
              style: GoogleFonts.poppins(fontSize: 12),
            ),
            backgroundColor: const Color(0xFF1E293B),
          ),
        );
      }
    }
  }

  Future<void> _sendComment(MenfessPost post) async {
    if (_isSubmittingComment) return;
    final text = _commentController.text.trim();
    final imagePath = _selectedCommentImagePath;
    if (text.isEmpty && (imagePath == null || imagePath.isEmpty)) return;

    final replyingTo = _replyingToComment;
    final replyingAuthor = _replyingToAuthor;
    _isSubmittingComment = true;
    try {
      final result = replyingTo != null
          ? await MenfessStore.instance.addReply(
              post.id,
              replyingTo.id,
              text,
              replyToUser: replyingAuthor,
              imagePath: imagePath,
            )
          : await MenfessStore.instance.addComment(
              post.id,
              text,
              imagePath: imagePath,
            );
      if (!mounted) return;
      if (!result.success) {
        _showMutationError(result.errorMessage);
        return;
      }

      if (replyingTo != null &&
          _replyingToComment?.id == replyingTo.id) {
        setState(() {
          _replyingToComment = null;
          _replyingToAuthor = null;
          _showEmojiPicker = false;
          if (_selectedCommentImagePath == imagePath) {
            _selectedCommentImagePath = null;
          }
        });
      } else {
        setState(() {
          _showEmojiPicker = false;
          if (_selectedCommentImagePath == imagePath) {
            _selectedCommentImagePath = null;
          }
        });
      }

      if (_commentController.text.trim() == text) {
        _commentController.clear();
      }
      _focusNode.unfocus();

      // Scroll to bottom after new comment
      Future.delayed(const Duration(milliseconds: 250), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } finally {
      _isSubmittingComment = false;
    }
  }

  void _startReply(MenfessComment parentComment, {String? targetAuthor}) {
    setState(() {
      _replyingToComment = parentComment;
      _replyingToAuthor = targetAuthor ?? parentComment.authorName;
      _showEmojiPicker = false;
    });
    _focusNode.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyingToComment = null;
      _replyingToAuthor = null;
    });
  }

  Future<void> _showLocationOptions(MenfessPost post) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1523),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF334155),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Kirim Lokasi',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pilih cara berbagi lokasi',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 20),

              // Opsi 1: Lokasi Terkini
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  _sendCurrentLocation(post);
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131A28),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF1E293B)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F2033),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.my_location_rounded,
                          color: Color(0xFF38BDF8),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lokasi Terkini',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Kirim koordinat GPS kamu sekarang',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Opsi 2: Pilih di Peta
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  _openMapPicker(post);
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131A28),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF1E293B)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F2033),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.map_rounded,
                          color: Color(0xFF38BDF8),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilih di Peta',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Tap lokasi manapun di peta',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendCurrentLocation(MenfessPost post) async {
    setState(() => _isFetchingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Izin lokasi ditolak. Aktifkan di pengaturan browser.',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
              backgroundColor: const Color(0xFF1E293B),
            ),
          );
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      await _submitLocationComment(post, pos.latitude, pos.longitude);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal mendapatkan lokasi: ${e.toString()}',
              style: GoogleFonts.poppins(fontSize: 12),
            ),
            backgroundColor: const Color(0xFF1E293B),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isFetchingLocation = false);
    }
  }

  Widget _buildMapControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(10),
        elevation: 3,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }

  Future<void> _searchMapLocation(
    String query,
    MapController mapController,
    ValueChanged<LatLng> onResult,
  ) async {
    final search = query.trim();
    if (search.isEmpty) return;

    if (mounted) setState(() => _isSearchingMap = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': search,
        'format': 'json',
        'limit': '1',
        'countrycodes': 'id',
      });
      final response = await http.get(
        uri,
        headers: const {'User-Agent': 'Talkie Flutter App'},
      );

      if (response.statusCode != 200) {
        throw Exception('Pencarian gagal');
      }

      final results = jsonDecode(response.body) as List<dynamic>;
      if (results.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Lokasi "$search" tidak ditemukan',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
              backgroundColor: const Color(0xFF1E293B),
            ),
          );
        }
        return;
      }

      final result = results.first as Map<String, dynamic>;
      final latLng = LatLng(
        double.parse(result['lat'] as String),
        double.parse(result['lon'] as String),
      );
      mapController.move(latLng, 16);
      onResult(latLng);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal mencari lokasi',
              style: GoogleFonts.poppins(fontSize: 12),
            ),
            backgroundColor: const Color(0xFF1E293B),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearchingMap = false);
    }
  }

  Future<void> _openMapPicker(MenfessPost post) async {
    // Default center: Indonesia
    LatLng center = const LatLng(-2.5, 118.0);

    // Try to get current position for initial center (optional, no spinner)
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
          ),
        );
        center = LatLng(pos.latitude, pos.longitude);
      }
    } catch (_) {}

    if (!mounted) return;

    final MapController mapController = MapController();
    LatLng? selectedPin;
    _mapSearchController.clear();
    _isSearchingMap = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Color(0xFF0F1523),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF334155),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF94A3B8),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Pilih Lokasi',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (selectedPin != null)
                          GestureDetector(
                            onTap: () {
                              Navigator.pop(ctx);
                              unawaited(
                                _submitLocationComment(
                                  post,
                                  selectedPin!.latitude,
                                  selectedPin!.longitude,
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF38BDF8),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Kirim',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Hint text
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      selectedPin == null
                          ? 'Tap pada peta untuk memilih lokasi'
                          : '📍 ${selectedPin!.latitude.toStringAsFixed(5)}, ${selectedPin!.longitude.toStringAsFixed(5)}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: selectedPin == null
                            ? const Color(0xFF64748B)
                            : const Color(0xFF38BDF8),
                        fontWeight: selectedPin == null
                            ? FontWeight.normal
                            : FontWeight.w600,
                      ),
                    ),
                  ),

                  // Location search
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: TextField(
                      controller: _mapSearchController,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                      textInputAction: TextInputAction.search,
                      onSubmitted: (value) async {
                        await _searchMapLocation(value, mapController, (
                          latLng,
                        ) {
                          setModalState(() => selectedPin = latLng);
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Cari lokasi...',
                        hintStyle: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF1E293B),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF94A3B8),
                          size: 20,
                        ),
                        suffixIcon: IconButton(
                          tooltip: 'Cari',
                          onPressed: _isSearchingMap
                              ? null
                              : () async {
                                  await _searchMapLocation(
                                    _mapSearchController.text,
                                    mapController,
                                    (latLng) {
                                      setModalState(() => selectedPin = latLng);
                                    },
                                  );
                                },
                          icon: _isSearchingMap
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF38BDF8),
                                  ),
                                )
                              : const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Color(0xFF38BDF8),
                                  size: 20,
                                ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  // Map
                  Expanded(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(20),
                      ),
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: mapController,
                            options: MapOptions(
                              initialCenter: center,
                              initialZoom: 5.0,
                              minZoom: 2.0,
                              maxZoom: 20.0,
                              onTap: (tapPosition, point) {
                                setModalState(() {
                                  selectedPin = point;
                                });
                              },
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                                userAgentPackageName: 'com.talkie.app',
                                maxZoom: 20,
                              ),
                              if (selectedPin != null)
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: selectedPin!,
                                      width: 44,
                                      height: 44,
                                      child: const Icon(
                                        Icons.location_pin,
                                        color: Color(0xFFEF4444),
                                        size: 44,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          Positioned(
                            right: 12,
                            bottom: 16,
                            child: Column(
                              children: [
                                _buildMapControlButton(
                                  icon: Icons.add_rounded,
                                  tooltip: 'Perbesar',
                                  onTap: () => mapController.move(
                                    mapController.camera.center,
                                    (mapController.camera.zoom + 1).clamp(
                                      2.0,
                                      20.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _buildMapControlButton(
                                  icon: Icons.remove_rounded,
                                  tooltip: 'Perkecil',
                                  onTap: () => mapController.move(
                                    mapController.camera.center,
                                    (mapController.camera.zoom - 1).clamp(
                                      2.0,
                                      20.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _buildMapControlButton(
                                  icon: Icons.my_location_rounded,
                                  tooltip: 'Lokasi saya',
                                  onTap: () async {
                                    try {
                                      final pos =
                                          await Geolocator.getCurrentPosition(
                                            locationSettings:
                                                const LocationSettings(
                                                  accuracy:
                                                      LocationAccuracy.low,
                                                ),
                                          );
                                      final latLng = LatLng(
                                        pos.latitude,
                                        pos.longitude,
                                      );
                                      mapController.move(latLng, 16);
                                      setModalState(() => selectedPin = latLng);
                                    } catch (_) {}
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitLocationComment(
    MenfessPost post,
    double lat,
    double lng,
  ) async {
    if (_isSubmittingComment) return;
    final latStr = lat.toStringAsFixed(6);
    final lngStr = lng.toStringAsFixed(6);
    final mapsUrl = 'https://maps.google.com/?q=$latStr,$lngStr';
    final locationText = '📍 Lokasi: $mapsUrl';
    final replyingTo = _replyingToComment;
    final replyingAuthor = _replyingToAuthor;

    _isSubmittingComment = true;
    try {
      final result = replyingTo != null
          ? await MenfessStore.instance.addReply(
              post.id,
              replyingTo.id,
              locationText,
              replyToUser: replyingAuthor,
            )
          : await MenfessStore.instance.addComment(post.id, locationText);
      if (!mounted) return;
      if (!result.success) {
        _showMutationError(result.errorMessage);
        return;
      }

      if (replyingTo != null && _replyingToComment?.id == replyingTo.id) {
        setState(() {
          _replyingToComment = null;
          _replyingToAuthor = null;
          _showEmojiPicker = false;
        });
      } else {
        setState(() {
          _showEmojiPicker = false;
        });
      }

      Future.delayed(const Duration(milliseconds: 250), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } finally {
      _isSubmittingComment = false;
    }
  }

  void _toggleEmojiPicker() {
    if (_showEmojiPicker) {
      setState(() {
        _showEmojiPicker = false;
      });
      _focusNode.requestFocus();
    } else {
      _focusNode.unfocus();
      setState(() {
        _showEmojiPicker = true;
      });
    }
  }

  void _insertEmoji(String emoji) {
    final text = _commentController.text;
    final selection = _commentController.selection;
    final start = selection.start < 0 ? text.length : selection.start;
    final end = selection.end < 0 ? text.length : selection.end;

    final newText = text.replaceRange(start, end, emoji);
    _commentController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  void _deleteEmoji() {
    final text = _commentController.text;
    if (text.isEmpty) return;

    final selection = _commentController.selection;
    final start = selection.start < 0 ? text.length : selection.start;
    final end = selection.end < 0 ? text.length : selection.end;

    if (start != end) {
      final newText = text.replaceRange(start, end, '');
      _commentController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: start),
      );
    } else if (start > 0) {
      final chars = text.characters;
      if (chars.isNotEmpty) {
        final newChars = chars.skipLast(1);
        final newText = newChars.string;
        _commentController.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_showEmojiPicker,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showEmojiPicker) {
          setState(() {
            _showEmojiPicker = false;
          });
        }
      },
      child: AnimatedBuilder(
        animation: MenfessStore.instance,
        builder: (context, _) {
          final post = MenfessStore.instance.getPostById(widget.postId);

          if (post == null) {
            return Scaffold(
              backgroundColor: const Color(0xFF080C14),
              body: SafeArea(
                child: Center(
                  child: _isLoadingPost
                      ? const CircularProgressIndicator(
                          color: Color(0xFF38BDF8),
                        )
                      : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF131A28),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.article_outlined,
                          size: 30,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Postingan tidak ditemukan',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Kembali',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return Scaffold(
            backgroundColor: const Color(0xFF080C14),
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // ===== Top Bar (Back Button + Title) =====
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF131A28),
                                border: Border.all(
                                  color: const Color(0xFF222E42),
                                  width: 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.chevron_left_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          'Detail Menfess',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ===== Scrollable Content (Post Card + Balasan Warga) =====
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ===== Main Menfess Post Card =====
                          _buildMainPostCard(post),

                          const SizedBox(height: 20),

                          // ===== Section Header: Balasan Warga (Badge Count) =====
                          Row(
                            children: [
                              Text(
                                'Komentar',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${post.comments.length > post.repliesCount ? post.comments.length : post.repliesCount}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF93C5FD),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // ===== Comments List =====
                          if (post.comments.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Text(
                                  'Belum ada Komentar.\nJadilah yang pertama!',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            )
                          else
                            ...post.comments.map((comment) {
                              return _buildCommentCard(post, comment);
                            }),

                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // ===== Bottom Reply Bar =====
                  _buildBottomReplyBar(post),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // Main Post Card (Image 2 Top)
  // ==========================================
  Widget _buildMainPostCard(MenfessPost post) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1523),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Avatar, Username, Subtitle, Tag Badge
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: (!post.isAnonymous &&
                          post.userEmail != null &&
                          post.userEmail!.isNotEmpty &&
                          post.userEmail!.toLowerCase() !=
                              UserSession.instance.email.toLowerCase())
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => laman_profil_user(
                                userEmail: post.userEmail!,
                              ),
                            ),
                          );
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
                        backgroundColor: const Color(0xFF1E3A8A),
                      ),

                      const SizedBox(width: 12),

                      // Title and Handle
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
                              post.authorHandle,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Menu, Tag Chip & Category Badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  buildPostMenuButton(
                    context,
                    post,
                    onDeleted: () {
                      if (mounted) Navigator.of(context).pop();
                    },
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161F30),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF26354D),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      post.tag.startsWith('#') ? post.tag : '#${post.tag}',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF94A3B8),
                        fontSize: 12,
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
                        color: const Color(0xFF2563EB).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.3),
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

          // Target Pill (e.g. [Ikie] Buat abang' FH angkatan 22...)
          if (post.targetTitle != null && post.targetTitle!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

          // Post Text Content
          Text(
            post.content,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              height: 1.5,
              color: const Color(0xFFE2E8F0),
            ),
          ),

          if (post.imagePath != null && post.imagePath!.isNotEmpty) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: post.imagePath!.startsWith('assets/')
                  ? Image.asset(
                      post.imagePath!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 240,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    )
                  : (post.imagePath!.startsWith('https://') ||
                        post.imagePath!.startsWith('http://') ||
                        post.imagePath!.startsWith('blob:'))
                  ? Image.network(
                      post.imagePath!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 240,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    )
                  : kIsWeb
                  ? const SizedBox.shrink()
                  : Image.file(
                      File(post.imagePath!),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 240,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
            ),
          ],

          if (post.videoPath != null && post.videoPath!.isNotEmpty) ...[
            const SizedBox(height: 14),
            MenfessVideoPlayer(videoPath: post.videoPath!, maxHeight: 420),
          ],

          const SizedBox(height: 16),

          // Action Buttons: Likes, Comments, Repost, Bookmark
          Row(
            children: [
              // Like
              GestureDetector(
                onTap: () => unawaited(_handleToggleLike(post)),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  children: [
                    Icon(
                      post.isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 20,
                      color: post.isLiked
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      post.formattedLikes,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: post.isLiked
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 22),

              // Balasan Count
              Row(
                children: [
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 19,
                    color: Color(0xFF94A3B8),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${post.repliesCount > 0 ? post.repliesCount : post.comments.length} Balasan',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 22),

              // Repost Count
              GestureDetector(
                onTap: () => showRepostPrivacySheet(context, post),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  children: [
                    Icon(
                      Icons.repeat_rounded,
                      size: 20,
                      color: post.isReposted
                          ? const Color(0xFF10B981)
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      post.formattedReposts,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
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

              // Bookmark
              GestureDetector(
                onTap: () => unawaited(_handleToggleSave(post)),
                behavior: HitTestBehavior.opaque,
                child: Icon(
                  post.isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 21,
                  color: post.isSaved
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // Individual Comment Card (TikTok-Style Thread)
  // ==========================================
  Widget _buildCommentCard(MenfessPost post, MenfessComment comment) {
    final isCollapsed = _collapsedParentCommentIds.contains(comment.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1523),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1D283C), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== Main Comment Row =====
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              GestureDetector(
                onTap: (comment.userEmail != null &&
                        comment.userEmail!.isNotEmpty &&
                        comment.userEmail!.toLowerCase() !=
                            UserSession.instance.email.toLowerCase())
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => laman_profil_user(
                              userEmail: comment.userEmail!,
                            ),
                          ),
                        );
                      }
                    : null,
                child: UserAvatar(
                  memoryBytes: comment.userEmail?.toLowerCase() ==
                          UserSession.instance.email.toLowerCase()
                      ? UserSession.instance.localAvatarBytes
                      : null,
                  avatarUrl: comment.userEmail?.toLowerCase() ==
                          UserSession.instance.email.toLowerCase()
                      ? (UserSession.instance.avatarUrl ?? comment.avatarUrl)
                      : comment.avatarUrl,
                  initials: comment.avatarInitials ??
                      (comment.authorName.isNotEmpty
                          ? comment.authorName[0].toUpperCase()
                          : '?'),
                  size: 36,
                  fontSize: 12.5,
                  backgroundColor: comment.avatarBgColor,
                ),
              ),

              const SizedBox(width: 12),

              // Comment Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name & Time
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  comment.authorName,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Text(
                                ' • ${comment.timeAgo}',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        buildCommentMenuButton(
                          context,
                          postId: post.id,
                          comment: comment,
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    // Comment Text
                    if (comment.text.isNotEmpty)
                      _buildCommentText(comment.text),
                    if (comment.imagePath != null &&
                        comment.imagePath!.isNotEmpty) ...[
                      if (comment.text.isNotEmpty) const SizedBox(height: 8),
                      _buildCommentImage(comment.imagePath!),
                    ],

                    const SizedBox(height: 8),

                    // Balas Link & Like Count
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => _startReply(
                            comment,
                            targetAuthor: comment.authorName,
                          ),
                          behavior: HitTestBehavior.opaque,
                          child: Text(
                            'Balas',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF38BDF8),
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Like Button
                        GestureDetector(
                          onTap: () => unawaited(
                            _handleCommentLike(post, comment.id),
                          ),
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            children: [
                              Icon(
                                comment.isLiked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 14,
                                color: comment.isLiked
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${comment.likesCount}',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: comment.isLiked
                                      ? const Color(0xFFEF4444)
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
            ],
          ),

          // ===== Nested Replies (TikTok Style) =====
          if (comment.replies.isNotEmpty) ...[
            if (isCollapsed)
              GestureDetector(
                onTap: () {
                  setState(() {
                    _collapsedParentCommentIds.remove(comment.id);
                  });
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(left: 48, top: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 1.2,
                        color: const Color(0xFF334155),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Lihat ${comment.replies.length} Komentar',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Color(0xFF94A3B8),
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // List of nested replies
                    ...comment.replies.map((reply) {
                      return _buildNestedReplyItem(post, comment, reply);
                    }),

                    // Option to hide replies
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _collapsedParentCommentIds.add(comment.id);
                        });
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 48,
                          top: 8,
                          bottom: 2,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 1.2,
                              color: const Color(0xFF334155),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Sembunyikan balasan',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 15,
                              color: Color(0xFF64748B),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // Nested Reply Item (TikTok-Style Indented)
  // ==========================================
  Widget _buildNestedReplyItem(
    MenfessPost post,
    MenfessComment parentComment,
    MenfessComment reply,
  ) {
    return Container(
      margin: const EdgeInsets.only(left: 36, top: 10),
      padding: const EdgeInsets.only(left: 10),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: Color(0xFF1E293B), width: 1.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sub-avatar (smaller, 28x28)
          GestureDetector(
            onTap: (reply.userEmail != null &&
                    reply.userEmail!.isNotEmpty &&
                    reply.userEmail!.toLowerCase() !=
                        UserSession.instance.email.toLowerCase())
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => laman_profil_user(
                          userEmail: reply.userEmail!,
                        ),
                      ),
                    );
                  }
                : null,
            child: UserAvatar(
              memoryBytes: reply.userEmail?.toLowerCase() ==
                      UserSession.instance.email.toLowerCase()
                  ? UserSession.instance.localAvatarBytes
                  : null,
              avatarUrl: reply.userEmail?.toLowerCase() ==
                      UserSession.instance.email.toLowerCase()
                  ? (UserSession.instance.avatarUrl ?? reply.avatarUrl)
                  : reply.avatarUrl,
              initials: reply.avatarInitials ??
                  (reply.authorName.isNotEmpty
                      ? reply.authorName[0].toUpperCase()
                      : '?'),
              size: 28,
              fontSize: 10.5,
              backgroundColor: reply.avatarBgColor,
            ),
          ),

          const SizedBox(width: 10),

          // Reply Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name & Time
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              reply.authorName,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            ' • ${reply.timeAgo}',
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    buildCommentMenuButton(
                      context,
                      postId: post.id,
                      comment: reply,
                    ),
                  ],
                ),

                const SizedBox(height: 3),

                // Reply text with @replyToUser highlighted
                if (reply.text.isNotEmpty)
                  reply.text.startsWith('📍 Lokasi:')
                      ? _buildCommentText(reply.text)
                      : RichText(
                          text: TextSpan(
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              height: 1.4,
                              color: const Color(0xFFCBD5E1),
                            ),
                            children: [
                              if (reply.replyToUser != null &&
                                  reply.replyToUser!.isNotEmpty)
                                TextSpan(
                                  text: '@${reply.replyToUser} ',
                                  style: const TextStyle(
                                    color: Color(0xFF38BDF8),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              TextSpan(text: reply.text),
                            ],
                          ),
                        ),
                if (reply.imagePath != null && reply.imagePath!.isNotEmpty) ...[
                  if (reply.text.isNotEmpty) const SizedBox(height: 6),
                  _buildCommentImage(reply.imagePath!),
                ],

                const SizedBox(height: 6),

                // Balas button & Like button
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _startReply(
                        parentComment,
                        targetAuthor: reply.authorName,
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Text(
                        'Balas',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF38BDF8),
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Like Button
                    GestureDetector(
                      onTap: () => unawaited(
                        _handleReplyLike(post, parentComment.id, reply.id),
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          Icon(
                            reply.isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 13,
                            color: reply.isLiked
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${reply.likesCount}',
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: reply.isLiked
                                  ? const Color(0xFFEF4444)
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
        ],
      ),
    );
  }

  // ==========================================
  // Bottom Reply Bar with Emoji & TikTok Indicator
  // ==========================================
  Widget _buildBottomReplyBar(MenfessPost post) {
    final hasKeyboard = MediaQuery.of(context).viewInsets.bottom > 0;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0A0F1D),
        border: Border(top: BorderSide(color: Color(0xFF161F2E), width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // TikTok-style Replying-to indicator strip
          if (_replyingToComment != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF111827),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF1F2937), width: 1),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.reply_rounded,
                    size: 16,
                    color: Color(0xFF38BDF8),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF94A3B8),
                        ),
                        children: [
                          const TextSpan(text: 'Membalas '),
                          TextSpan(
                            text:
                                '@${_replyingToAuthor ?? _replyingToComment!.authorName}',
                            style: const TextStyle(
                              color: Color(0xFF38BDF8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _cancelReply,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF1F2937),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Selected Image Preview Strip
          if (_selectedCommentImagePath != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              decoration: const BoxDecoration(
                color: Color(0xFF0D1422),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF1F2937), width: 1),
                ),
              ),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 64,
                          height: 64,
                          child: _buildRawImageWidget(
                            _selectedCommentImagePath!,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: -6,
                        right: -6,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedCommentImagePath = null;
                            });
                          },
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFEF4444),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Foto siap dikirim',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Main input row
          Padding(
            padding: EdgeInsets.only(
              left: 14,
              right: 14,
              top: 10,
              bottom: _showEmojiPicker
                  ? 8
                  : (hasKeyboard
                        ? MediaQuery.of(context).viewInsets.bottom + 10
                        : MediaQuery.of(context).padding.bottom + 10),
            ),
            child: Row(
              children: [
                // Smiley circle button
                GestureDetector(
                  onTap: _toggleEmojiPicker,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _showEmojiPicker
                          ? const Color(0xFF2563EB)
                          : const Color(0xFF1E293B),
                      border: Border.all(
                        color: _showEmojiPicker
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFF334155),
                        width: 1.2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _showEmojiPicker
                          ? Icons.keyboard_rounded
                          : Icons.mood_rounded,
                      color: _showEmojiPicker
                          ? Colors.white
                          : const Color(0xFF94A3B8),
                      size: 21,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Location button
                GestureDetector(
                  onTap: _isFetchingLocation
                      ? null
                      : () => _showLocationOptions(post),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isFetchingLocation
                          ? const Color(0xFF2563EB)
                          : const Color(0xFF1E293B),
                      border: Border.all(
                        color: _isFetchingLocation
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFF334155),
                        width: 1.2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: _isFetchingLocation
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF38BDF8),
                            ),
                          )
                        : const Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFF94A3B8),
                            size: 21,
                          ),
                  ),
                ),

                const SizedBox(width: 8),

                // Photo upload button
                GestureDetector(
                  onTap: _pickCommentImage,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _selectedCommentImagePath != null
                          ? const Color(0xFF2563EB)
                          : const Color(0xFF1E293B),
                      border: Border.all(
                        color: _selectedCommentImagePath != null
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFF334155),
                        width: 1.2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _selectedCommentImagePath != null
                          ? Icons.image_rounded
                          : Icons.image_outlined,
                      color: _selectedCommentImagePath != null
                          ? Colors.white
                          : const Color(0xFF94A3B8),
                      size: 20,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Input text field
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131A28),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: _replyingToComment != null
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF222E42),
                        width: 1,
                      ),
                    ),
                    child: TextField(
                      controller: _commentController,
                      focusNode: _focusNode,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.white,
                      ),
                      onTap: () {
                        if (_showEmojiPicker) {
                          setState(() {
                            _showEmojiPicker = false;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        hintText: _replyingToComment != null
                            ? 'Balas @${_replyingToAuthor ?? _replyingToComment!.authorName}...'
                            : 'Balas menfess ini secara rahasia...',
                        hintStyle: GoogleFonts.poppins(
                          fontSize: 12.5,
                          color: const Color(0xFF64748B),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _sendComment(post),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // Send paper plane button
                GestureDetector(
                  onTap: () => _sendComment(post),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF38BDF8),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Emoji Picker below the input bar
          if (_showEmojiPicker) _buildEmojiPicker(),
        ],
      ),
    );
  }

  // ==========================================
  // Comment Image Helper
  // ==========================================
  Widget _buildRawImageWidget(String path, {BoxFit fit = BoxFit.contain}) {
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    }
    if (path.startsWith('https://') ||
        path.startsWith('http://') ||
        path.startsWith('blob:')) {
      return Image.network(
        path,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    }
    if (kIsWeb) {
      return const SizedBox.shrink();
    }
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );
  }

  Widget _buildCommentImage(String imagePath) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 240, maxWidth: 280),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E293B), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: _buildRawImageWidget(imagePath, fit: BoxFit.contain),
      ),
    );
  }

  // ==========================================
  // Location Comment Bubble
  // ==========================================
  Widget _buildCommentText(String text) {
    if (text.startsWith('📍 Lokasi:')) {
      // Extract URL from "📍 Lokasi: https://maps.google.com/?q=lat,lng"
      final url = text.replaceFirst('📍 Lokasi: ', '').trim();
      // Extract lat,lng from URL
      final coordMatch = RegExp(r'q=([\d.\-]+),([\d.\-]+)').firstMatch(url);
      final coordText = coordMatch != null
          ? '${coordMatch.group(1)}, ${coordMatch.group(2)}'
          : url;

      return GestureDetector(
        onTap: () async {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0F2033),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF1D4E82), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 18,
                color: Color(0xFF38BDF8),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Berbagi Lokasi',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF38BDF8),
                      ),
                    ),
                    Text(
                      coordText,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                    Text(
                      'Ketuk untuk buka di Maps',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.open_in_new_rounded,
                size: 14,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      );
    }

    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 12.5,
        height: 1.4,
        color: const Color(0xFFCBD5E1),
      ),
    );
  }

  // ==========================================
  // Rich Emoji Picker Container
  // ==========================================
  Widget _buildEmojiPicker() {
    final activeCategory = _emojiCategories[_selectedEmojiCategory];
    final List<String> emojis = activeCategory['emojis'] as List<String>;

    return Container(
      height: 270,
      decoration: const BoxDecoration(
        color: Color(0xFF0A0F1D),
        border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Category navigation bar + backspace button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: const BoxDecoration(
                color: Color(0xFF0F1523),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF192233), width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: List.generate(_emojiCategories.length, (
                          index,
                        ) {
                          final cat = _emojiCategories[index];
                          final isSelected = _selectedEmojiCategory == index;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedEmojiCategory = index;
                              });
                            },
                            behavior: HitTestBehavior.opaque,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF1E3A8A)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF3B82F6)
                                      : const Color(0xFF1E293B),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    cat['icon'] as IconData,
                                    size: 14,
                                    color: isSelected
                                        ? const Color(0xFF60A5FA)
                                        : const Color(0xFF94A3B8),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    cat['name'] as String,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Backspace button
                  GestureDetector(
                    onTap: _deleteEmoji,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.backspace_outlined,
                        size: 16,
                        color: Color(0xFFCBD5E1),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Emojis Grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1.0,
                ),
                itemCount: emojis.length,
                itemBuilder: (context, index) {
                  final emoji = emojis[index];
                  return GestureDetector(
                    onTap: () => _insertEmoji(emoji),
                    behavior: HitTestBehavior.opaque,
                    child: Center(
                      child: Text(emoji, style: const TextStyle(fontSize: 25)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
