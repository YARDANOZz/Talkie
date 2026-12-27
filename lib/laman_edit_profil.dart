// ignore_for_file: camel_case_types

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talkie/laman_keamanan_privasi.dart';
import 'package:talkie/laman_login.dart';
import 'package:talkie/laman_ubah_sandi.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/firebase_auth_service.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/widgets/image_editor.dart';
import 'package:talkie/widgets/user_avatar.dart';

class laman_edit_profil extends StatefulWidget {
  const laman_edit_profil({super.key});

  @override
  State<laman_edit_profil> createState() => _laman_edit_profilState();
}

class _laman_edit_profilState extends State<laman_edit_profil> {
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _bioController;
  late final TextEditingController _emailController;

  Uint8List? _selectedAvatarBytes;
  String _selectedAvatarExt = 'jpg';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final session = UserSession.instance;
    _nameController = TextEditingController(text: session.displayName);
    _usernameController = TextEditingController(text: session.usernameWithoutAt);
    _bioController = TextEditingController(text: session.bio);
    _emailController = TextEditingController(text: session.email);
    _bioController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickProfilePhoto() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (image == null) return;

      if (!mounted) return;
      EditedImage? edited;
      try {
        edited = await editImageWithCropper(
          context: context,
          sourcePath: image.path,
          maxWidth: 800,
          maxHeight: 800,
          compressFormat: ImageCompressFormat.jpg,
          outputExtension: 'jpg',
          compressQuality: 85,
          fileNamePrefix: 'avatar',
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFEF4444),
            content: Text(
              'Gagal mengedit foto. Coba lagi.',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        );
        return;
      }

      if (edited == null) return;

      final ext = edited.extension.trim().toLowerCase();
      String? validationError;
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
        validationError = 'Format foto profil harus JPEG, PNG, atau WebP.';
      } else if (edited.bytes.isEmpty) {
        validationError = 'Hasil edit foto kosong. Coba lagi.';
      } else if (edited.bytes.length > talkieMaxImageBytes) {
        validationError = 'Ukuran foto profil maksimal 5 MB.';
      }
      if (validationError != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFEF4444),
            content: Text(
              validationError,
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _selectedAvatarBytes = edited!.bytes;
        _selectedAvatarExt = ext == 'jpeg' ? 'jpg' : ext;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          content: Text(
            'Gagal memilih foto: $e',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    final newName = _nameController.text.trim();
    final newUsername = _usernameController.text
        .trim()
        .replaceFirst(RegExp(r'^@+'), '');
    final newBio = _bioController.text.trim();

    if (newName.isEmpty || newUsername.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          content: Text(
            'Nama tampilan dan username tidak boleh kosong!',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final oldEmail = UserSession.instance.email;

    if (_selectedAvatarBytes != null) {
      final avatarError = await DatabaseApiService.instance.uploadAvatar(
        email: oldEmail,
        bytes: _selectedAvatarBytes!,
        extension: _selectedAvatarExt,
      );
      if (avatarError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFEF4444),
            content: Text(
              avatarError,
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        );
        setState(() => _isSaving = false);
        return;
      }
    }

    final error = await DatabaseApiService.instance.updateProfile(
      email: oldEmail,
      displayName: newName,
      handle: '@$newUsername',
      bio: newBio,
    );

    if (!mounted) return;
    if (error != null) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          content: Text(
            error,
            style: GoogleFonts.poppins(color: Colors.white),
          ),
        ),
      );
      return;
    }

    UserSession.instance.updateProfileLocally(
      displayName: newName,
      handle: '@$newUsername',
      bio: newBio,
      localAvatarBytes: _selectedAvatarBytes,
    );

    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF10B981),
        content: Text(
          'Perubahan profil berhasil disimpan!',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0B101C),
            border: Border(
              bottom: BorderSide(color: Color(0xFF161F2E), width: 1),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Edit Profil',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== Avatar & Ubah Foto =====
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickProfilePhoto,
                      behavior: HitTestBehavior.opaque,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          UserAvatar(
                            memoryBytes: _selectedAvatarBytes ??
                                UserSession.instance.localAvatarBytes,
                            avatarUrl: UserSession.instance.avatarUrl,
                            initials: UserSession.instance.avatarInitials,
                            size: 86,
                            fontSize: 28,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2563EB),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF080C14),
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: _pickProfilePhoto,
                      behavior: HitTestBehavior.opaque,
                      child: Text(
                        'Ubah Foto',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF38BDF8),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ===== Section 1: INFORMASI PROFIL =====
              Text(
                'INFORMASI PROFIL',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                  letterSpacing: 0.8,
                ),
              ),

              const SizedBox(height: 14),

              // Nama Tampilan
              Text(
                'Nama Tampilan',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101725),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1D283C), width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 13.5,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.verified_rounded,
                      size: 18,
                      color: Color(0xFF38BDF8),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Username
              Text(
                'Username',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101725),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1D283C), width: 1),
                ),
                child: Row(
                  children: [
                    Text(
                      '@ ',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF64748B),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _usernameController,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 13.5,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Bio / Status Mahasiswa
              Text(
                'Bio / Status Mahasiswa',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF101725),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1D283C), width: 1),
                ),
                child: TextField(
                  controller: _bioController,
                  maxLines: 2,
                  maxLength: 150,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${_bioController.text.length}/150 karakter',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Afiliasi Kampus
              Text(
                'Afiliasi Kampus',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1523),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1D283C), width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 24,
                      color: Color(0xFF38BDF8),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            UserSession.instance.campusFullName,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'NIM: ${UserSession.instance.nimMasked} (Angkatan \'${UserSession.instance.angkatan})',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF64748B),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF132B20),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF165338),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Terverifikasi ',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF34D399),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Color(0xFF34D399),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Email Terdaftar
              Text(
                'Email Terdaftar',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101725),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1D283C), width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _emailController,
                        readOnly: true,
                        enableInteractiveSelection: false,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF94A3B8),
                          fontSize: 13.5,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: Color(0xFF64748B),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Email akun terikat dengan Firebase Authentication dan tidak dapat diubah dari halaman ini.',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: const Color(0xFF64748B),
                ),
              ),

              const SizedBox(height: 28),

              // ===== Section 2: AKUN & PRIVASI TERINTEGRASI =====
              Text(
                'AKUN & PRIVASI TERINTEGRASI',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                  letterSpacing: 0.8,
                ),
              ),

              const SizedBox(height: 14),

              // Container Box grouping Ubah Kata Sandi & Keamanan & Privasi
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1523),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF1D283C),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  children: [
                    // Ubah Kata Sandi
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const laman_ubah_sandi(),
                          ),
                        );
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: Color(0xFF15223A),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.history_rounded,
                                size: 20,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ubah Kata Sandi',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Terakhir diperbarui 2 bulan lalu',
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF64748B),
                                      fontSize: 11.5,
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

                    const Divider(
                      height: 1,
                      color: Color(0xFF1C273B),
                      indent: 14,
                      endIndent: 14,
                    ),

                    // Keamanan & Privasi
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const laman_keamanan_privasi(),
                          ),
                        );
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: Color(0xFF15223A),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.shield_outlined,
                                size: 20,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Keamanan & Privasi',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Atur Keamanan Dan Privasi Anda',
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF64748B),
                                      fontSize: 11.5,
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
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Button: Simpan Perubahan
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveProfile,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.save_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                  label: Text(
                    _isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F6EF7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    elevation: 0,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Button: Keluar Akun
              GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: const Color(0xFF0F1523),
                      title: Text(
                        'Keluar Akun?',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      content: Text(
                        'Apakah Anda yakin ingin keluar dari akun Talkie?',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            'Batal',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final firebaseReady =
                                FirebaseAuthService.instance.isFirebaseReady;
                            await FirebaseAuthService.instance.signOut();
                            if (!context.mounted) return;
                            if (firebaseReady) {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                            } else {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const laman_login(),
                                ),
                                (route) => false,
                              );
                            }
                          },
                          child: Text(
                            'Keluar',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFEF4444),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F1523),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF1D283C),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: Color(0xFF33161C),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.logout_rounded,
                          size: 20,
                          color: Color(0xFFF87171),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Keluar Akun',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Sesi kamu akan diakhiri di perangkat ini',
                              style: GoogleFonts.poppins(
                                color: const Color(0xFF64748B),
                                fontSize: 11.5,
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
            ],
          ),
        ),
      ),
    );
  }
}
