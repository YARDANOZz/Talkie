// ignore_for_file: camel_case_types

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/services/chat_media_service.dart';
import 'package:talkie/services/sticker_store.dart';
import 'package:video_player/video_player.dart';

String _formatChatDuration(Duration duration) {
  final total = duration.inSeconds;
  final minutes = (total ~/ 60).toString().padLeft(2, '0');
  final seconds = (total % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

String _fileNameFromMediaPath(String path, String fallback) {
  final uri = Uri.tryParse(path);
  if (uri != null && uri.pathSegments.isNotEmpty) {
    final segment = uri.pathSegments.last.trim();
    if (segment.isNotEmpty) return segment;
  }
  if (!path.startsWith('http') && !path.startsWith('assets/')) {
    final segments = path.replaceAll('\\', '/').split('/');
    if (segments.isNotEmpty && segments.last.trim().isNotEmpty) {
      return segments.last.trim();
    }
  }
  return fallback;
}

class ChatMediaImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;

  const ChatMediaImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
  });

  Widget _fallback() {
    return placeholder ??
        Container(
          color: const Color(0xFF1E293B),
          alignment: Alignment.center,
          child: const Icon(
            Icons.broken_image_rounded,
            color: Color(0xFF64748B),
            size: 34,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final clean = path?.trim() ?? '';
    if (clean.isEmpty) return _fallback();

    if (clean.startsWith('assets/')) {
      return Image.asset(
        clean,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    if (clean.startsWith('http://') ||
        clean.startsWith('https://') ||
        clean.startsWith('blob:')) {
      return Image.network(
        clean,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: const Color(0xFF101725),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF38BDF8),
              ),
            ),
          );
        },
      );
    }

    if (kIsWeb) return _fallback();

    final file = File(clean);
    if (!file.existsSync()) return _fallback();
    return Image.file(
      file,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }
}

class laman_penampil_foto_chat extends StatefulWidget {
  final String mediaPath;
  final String? fileName;
  final String? caption;
  final bool allowStickerSave;

  const laman_penampil_foto_chat({
    super.key,
    required this.mediaPath,
    this.fileName,
    this.caption,
    this.allowStickerSave = true,
  });

  @override
  State<laman_penampil_foto_chat> createState() =>
      _laman_penampil_foto_chatState();
}

class _laman_penampil_foto_chatState extends State<laman_penampil_foto_chat> {
  bool _busy = false;

  String get _resolvedFileName {
    final provided = widget.fileName?.trim() ?? '';
    if (provided.isNotEmpty) return provided;
    return _fileNameFromMediaPath(
      widget.mediaPath,
      'talkie_foto_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF0F1523),
        content: Text(
          text,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
        ),
      ),
    );
  }

  Future<void> _handleDownload() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await readBytesFromMediaPath(widget.mediaPath);
      if (bytes == null || bytes.isEmpty) {
        _showMessage('Gagal mengunduh media.');
        return;
      }
      final location = await saveBytesToDevice(
        bytes: bytes,
        fileName: _resolvedFileName,
      );
      _showMessage('Foto disimpan di $location');
    } catch (e) {
      _showMessage('Gagal menyimpan foto ke perangkat.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSaveSticker() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await readBytesFromMediaPath(widget.mediaPath);
      if (bytes == null || bytes.isEmpty) {
        _showMessage('Gagal membaca gambar untuk stiker.');
        return;
      }
      final name = _resolvedFileName;
      final rawExt = name.contains('.')
          ? name.split('.').last.toLowerCase()
          : '';
      final ext = const ['jpg', 'jpeg', 'png', 'webp'].contains(rawExt)
          ? rawExt
          : 'png';
      await StickerStore.instance.addStickerBytes(bytes, extension: ext);
      _showMessage('Stiker disimpan ke koleksi.');
    } catch (e) {
      _showMessage('Gagal menyimpan stiker.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.55),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _resolvedFileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (widget.allowStickerSave)
            IconButton(
              tooltip: 'Simpan sebagai stiker',
              onPressed: _busy ? null : _handleSaveSticker,
              icon: const Icon(Icons.emoji_emotions_outlined),
            ),
          IconButton(
            tooltip: 'Simpan ke perangkat',
            onPressed: _busy ? null : _handleDownload,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    child: ChatMediaImage(
                      path: widget.mediaPath,
                      fit: BoxFit.contain,
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                    ),
                  ),
                );
              },
            ),
          ),
          if ((widget.caption ?? '').trim().isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  widget.caption!.trim(),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class laman_penampil_video_chat extends StatefulWidget {
  final String mediaPath;
  final String? fileName;

  const laman_penampil_video_chat({
    super.key,
    required this.mediaPath,
    this.fileName,
  });

  @override
  State<laman_penampil_video_chat> createState() =>
      _laman_penampil_video_chatState();
}

class _laman_penampil_video_chatState extends State<laman_penampil_video_chat> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _isMuted = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    final path = widget.mediaPath.trim();
    if (path.isEmpty) {
      setState(() => _hasError = true);
      return;
    }
    final controller =
        (path.startsWith('http://') || path.startsWith('https://'))
        ? VideoPlayerController.networkUrl(Uri.parse(path))
        : VideoPlayerController.file(File(path));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(false);
      controller.addListener(_onControllerChanged);
      if (!mounted) return;
      setState(() => _initialized = true);
      await controller.play();
    } catch (e) {
      debugPrint('Talkie video viewer init error: $e');
      if (mounted) setState(() => _hasError = true);
    }
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onControllerChanged);
      controller.dispose();
    }
    super.dispose();
  }

  String get _resolvedFileName {
    final provided = widget.fileName?.trim() ?? '';
    if (provided.isNotEmpty) return provided;
    return _fileNameFromMediaPath(
      widget.mediaPath,
      'talkie_video_${DateTime.now().millisecondsSinceEpoch}.mp4',
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF0F1523),
        content: Text(
          text,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
        ),
      ),
    );
  }

  void _togglePlay() {
    final controller = _controller;
    if (controller == null || !_initialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration &&
          controller.value.duration > Duration.zero) {
        controller.seekTo(Duration.zero);
      }
      controller.play();
    }
  }

  void _skipBy(Duration offset) {
    final controller = _controller;
    if (controller == null || !_initialized) return;
    final duration = controller.value.duration;
    var target = controller.value.position + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    controller.seekTo(target);
  }

  void _toggleMute() {
    final controller = _controller;
    if (controller == null || !_initialized) return;
    setState(() {
      _isMuted = !_isMuted;
      controller.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  Future<void> _handleDownload() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final bytes = await readBytesFromMediaPath(widget.mediaPath);
      if (bytes == null || bytes.isEmpty) {
        _showMessage('Gagal mengunduh video.');
        return;
      }
      final location = await saveBytesToDevice(
        bytes: bytes,
        fileName: _resolvedFileName,
      );
      _showMessage('Video disimpan di $location');
    } catch (e) {
      _showMessage('Gagal menyimpan video ke perangkat.');
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final value = controller?.value;
    final duration = value?.duration ?? Duration.zero;
    final position = value?.position ?? Duration.zero;
    final maxMs = duration.inMilliseconds > 0 ? duration.inMilliseconds : 1;
    final currentMs = position.inMilliseconds.clamp(0, maxMs).toDouble();
    final isPlaying = value?.isPlaying ?? false;
    final aspectRatio = (value != null && value.aspectRatio > 0)
        ? value.aspectRatio
        : 16 / 9;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.6),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _resolvedFileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Simpan video',
            onPressed: _isDownloading ? null : _handleDownload,
            icon: _isDownloading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: _hasError
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.videocam_off_rounded,
                      color: Color(0xFF64748B),
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Video tidak dapat diputar.',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF94A3B8),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              )
            : !_initialized || controller == null
            ? const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Color(0xFF38BDF8),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _togglePlay,
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: aspectRatio,
                          child: VideoPlayer(controller),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                    decoration: const BoxDecoration(color: Color(0xFF0B101C)),
                    child: Column(
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            activeTrackColor: const Color(0xFF38BDF8),
                            inactiveTrackColor: const Color(0xFF334155),
                            thumbColor: const Color(0xFF38BDF8),
                            overlayColor: const Color(0x3338BDF8),
                          ),
                          child: Slider(
                            value: currentMs,
                            min: 0,
                            max: maxMs.toDouble(),
                            onChanged: (valueMs) {
                              controller.seekTo(
                                Duration(milliseconds: valueMs.round()),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            children: [
                              Text(
                                _formatChatDuration(position),
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF94A3B8),
                                  fontSize: 11,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _formatChatDuration(duration),
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF94A3B8),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: 'Mundur 10 detik',
                              onPressed: () =>
                                  _skipBy(const Duration(seconds: -10)),
                              icon: const Icon(
                                Icons.replay_10_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: _togglePlay,
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2563EB),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : (position >= duration &&
                                                duration > Duration.zero
                                            ? Icons.replay_rounded
                                            : Icons.play_arrow_rounded),
                                  color: Colors.white,
                                  size: 32,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              tooltip: 'Maju 10 detik',
                              onPressed: () =>
                                  _skipBy(const Duration(seconds: 10)),
                              icon: const Icon(
                                Icons.forward_10_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: _isMuted ? 'Nyalakan suara' : 'Bisukan',
                              onPressed: _toggleMute,
                              icon: Icon(
                                _isMuted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                                color: Colors.white,
                              ),
                            ),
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
}

class ChatVideoThumbnail extends StatefulWidget {
  final String mediaPath;
  final String? fileName;
  final VoidCallback onTap;
  final double height;

  const ChatVideoThumbnail({
    super.key,
    required this.mediaPath,
    this.fileName,
    required this.onTap,
    this.height = 180,
  });

  @override
  State<ChatVideoThumbnail> createState() => _ChatVideoThumbnailState();
}

class _ChatVideoThumbnailState extends State<ChatVideoThumbnail> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    final path = widget.mediaPath.trim();
    if (path.isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }
    final controller =
        (path.startsWith('http://') || path.startsWith('https://'))
        ? VideoPlayerController.networkUrl(Uri.parse(path))
        : VideoPlayerController.file(File(path));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.seekTo(Duration.zero);
      if (!mounted) return;
      setState(() => _initialized = true);
    } catch (e) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final duration = controller?.value.duration ?? Duration.zero;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: const Color(0xFF0B101D)),
              if (_initialized && controller != null)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: controller.value.size.width > 0
                        ? controller.value.size.width
                        : 320,
                    height: controller.value.size.height > 0
                        ? controller.value.size.height
                        : 180,
                    child: VideoPlayer(controller),
                  ),
                )
              else
                Center(
                  child: Icon(
                    _hasError
                        ? Icons.videocam_off_rounded
                        : Icons.movie_creation_outlined,
                    color: const Color(0xFF38BDF8),
                    size: 38,
                  ),
                ),
              Center(
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF38BDF8),
                      width: 1.4,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.66),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    duration > Duration.zero
                        ? _formatChatDuration(duration)
                        : 'Video',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 10,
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
}

class ChatAudioBubble extends StatefulWidget {
  final String mediaPath;
  final String? fileName;
  final String? duration;
  final bool isMe;

  const ChatAudioBubble({
    super.key,
    required this.mediaPath,
    this.fileName,
    this.duration,
    required this.isMe,
  });

  @override
  State<ChatAudioBubble> createState() => _ChatAudioBubbleState();
}

class _ChatAudioBubbleState extends State<ChatAudioBubble> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _initializing = false;
  bool _hasError = false;
  bool _isDownloading = false;

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onControllerChanged);
      controller.dispose();
    }
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _togglePlay() async {
    if (_initializing) return;
    final path = widget.mediaPath.trim();
    if (path.isEmpty) {
      setState(() => _hasError = true);
      return;
    }

    if (_controller == null) {
      setState(() {
        _initializing = true;
        _hasError = false;
      });
      final controller =
          (path.startsWith('http://') || path.startsWith('https://'))
          ? VideoPlayerController.networkUrl(Uri.parse(path))
          : VideoPlayerController.file(File(path));
      _controller = controller;
      try {
        await controller.initialize();
        await controller.setLooping(false);
        controller.addListener(_onControllerChanged);
        if (!mounted) return;
        setState(() {
          _initialized = true;
          _initializing = false;
        });
        await controller.play();
      } catch (e) {
        if (mounted) {
          setState(() {
            _initializing = false;
            _hasError = true;
          });
        }
        return;
      }
    } else {
      final controller = _controller!;
      if (!_initialized) return;
      if (controller.value.isPlaying) {
        await controller.pause();
      } else {
        if (controller.value.position >= controller.value.duration &&
            controller.value.duration > Duration.zero) {
          await controller.seekTo(Duration.zero);
        }
        await controller.play();
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _download() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    final name = widget.fileName?.trim().isNotEmpty == true
        ? widget.fileName!.trim()
        : _fileNameFromMediaPath(widget.mediaPath, 'talkie_audio.mp3');
    try {
      final bytes = await readBytesFromMediaPath(widget.mediaPath);
      if (bytes == null || bytes.isEmpty) {
        _showMessage('Gagal mengunduh audio.');
        return;
      }
      final location = await saveBytesToDevice(bytes: bytes, fileName: name);
      _showMessage('Audio disimpan di $location');
    } catch (_) {
      _showMessage('Gagal menyimpan audio.');
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF0F1523),
        content: Text(
          text,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final value = controller?.value;
    final position = value?.position ?? Duration.zero;
    final duration = value?.duration ?? Duration.zero;
    final isPlaying = value?.isPlaying ?? false;
    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final title = widget.fileName?.trim().isNotEmpty == true
        ? widget.fileName!.trim()
        : 'Pesan Suara';
    final subtitle = _initialized && duration > Duration.zero
        ? '${_formatChatDuration(position)} / ${_formatChatDuration(duration)}'
        : (widget.duration?.trim().isNotEmpty == true
              ? widget.duration!.trim()
              : 'Audio');
    final foreground = widget.isMe ? Colors.white : const Color(0xFFE2E8F0);
    final subColor = widget.isMe
        ? Colors.white.withValues(alpha: 0.74)
        : const Color(0xFF94A3B8);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _initializing ? null : _togglePlay,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: widget.isMe
                  ? Colors.white.withValues(alpha: 0.18)
                  : const Color(0xFF162032),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: _initializing
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  )
                : Icon(
                    _hasError
                        ? Icons.error_outline_rounded
                        : (isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded),
                    color: foreground,
                    size: 22,
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: foreground,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 3,
                  backgroundColor: widget.isMe
                      ? Colors.white24
                      : const Color(0xFF1E293B),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    widget.isMe ? Colors.white : const Color(0xFF38BDF8),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.poppins(color: subColor, fontSize: 10.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: _isDownloading ? null : _download,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(
              _isDownloading
                  ? Icons.hourglass_top_rounded
                  : Icons.download_rounded,
              color: subColor,
              size: 18,
            ),
          ),
        ),
      ],
    );
  }
}
