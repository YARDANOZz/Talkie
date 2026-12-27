import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_daftar.dart';
import 'package:talkie/laman_lupa_sandi.dart';
import 'package:talkie/laman_beranda.dart';
import 'package:talkie/services/firebase_auth_service.dart';

class laman_login extends StatefulWidget {
  const laman_login({super.key});

  @override
  State<laman_login> createState() => _laman_loginState();
}

class _laman_loginState extends State<laman_login> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _rememberMe = true;
  final bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (FirebaseAuthService.instance.hasActiveSession) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSendSignInEmailLink() async {
    final email = _emailController.text.trim();
    setState(() => _isLoading = true);
    final error = await FirebaseAuthService.instance.sendSignInLinkToEmail(
      email: email,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5),
            ),
            backgroundColor: const Color(0xFFD32F2F),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      return;
    }

    final linkCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) {
        bool verifying = false;
        String? dialogErr;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: const Color(0xFF0F1523),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFF1E293B)),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.mark_email_read_rounded,
                  color: Color(0xFF38BDF8),
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Link Masuk Terkirim!',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kami sudah mengirim link masuk ke $email. Buka inbox/spam lalu klik link tersebut.\n\nAtau tempel link dari email di bawah ini:',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF94A3B8),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: linkCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Tempel URL link masuk (opsional)',
                    hintStyle: GoogleFonts.poppins(
                      color: const Color(0xFF64748B),
                      fontSize: 11.5,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF131A28),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF222E42)),
                    ),
                  ),
                ),
                if (dialogErr != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dialogErr!,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFFEF4444),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: verifying ? null : () => Navigator.pop(ctx),
                child: Text(
                  'Tutup',
                  style: GoogleFonts.poppins(color: const Color(0xFF94A3B8)),
                ),
              ),
              ElevatedButton(
                onPressed: verifying
                    ? null
                    : () async {
                        final pasted = linkCtrl.text.trim();
                        if (pasted.isEmpty) {
                          Navigator.pop(ctx);
                          return;
                        }
                        setDialogState(() {
                          verifying = true;
                          dialogErr = null;
                        });
                        final err = await FirebaseAuthService.instance
                            .signInWithEmailLink(
                              email: email,
                              emailLink: pasted,
                            );
                        if (!ctx.mounted) return;
                        if (err != null) {
                          setDialogState(() {
                            verifying = false;
                            dialogErr = err;
                          });
                          return;
                        }
                        final firebaseReady =
                            FirebaseAuthService.instance.isFirebaseReady;
                        Navigator.pop(ctx);
                        if (!mounted) return;
                        if (firebaseReady) {
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                        } else {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const laman_beranda(),
                            ),
                            (route) => false,
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF587DBD),
                  foregroundColor: Colors.white,
                ),
                child: verifying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Verifikasi Link',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF587DBD), Color(0x00587DBD)],
            stops: [0.0, 0.32],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Spacer(flex: 5),

                          // ===== Logo + Glow =====
                          Center(
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                // Glow di belakang logo
                                Container(
                                  width: 220,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(100),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x4D587DBD),
                                        blurRadius: 75,
                                        spreadRadius: 25,
                                      ),
                                    ],
                                  ),
                                ),

                                // Teks TalKIe + Icon Chat Bubble
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'TalKIe',
                                        style: GoogleFonts.robotoSlab(
                                          fontSize: 52,
                                          fontWeight: FontWeight.w400,
                                          color: const Color(0xFF587DBD),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      Transform.translate(
                                        offset: const Offset(4, 2),
                                        child: Image.asset(
                                          'assets/images/logo_chat.png',
                                          width: 32,
                                          height: 26,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // ===== Tagline =====
                          Text(
                            'Share your thoughts, anonymously.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.bitter(
                              fontSize: 16,
                              color: const Color(0xFF7A7A7A),
                            ),
                          ),

                          const Spacer(flex: 4),

                          // ===== Input Email =====
                          Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: const Color(0xFF1E293B),
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                prefixIcon: const Icon(
                                  Icons.school_outlined,
                                  color: Color(0xFF9E9E9E),
                                  size: 22,
                                ),
                                hintText: 'Email Kampus (.ac.id)',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: const Color(0xFF9E9E9E),
                                  fontWeight: FontWeight.w400,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ===== Input Sandi =====
                          Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: const Color(0xFF1E293B),
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  color: Color(0xFF9E9E9E),
                                  size: 22,
                                ),
                                hintText: 'Masukkan Sandi',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: const Color(0xFF9E9E9E),
                                  fontWeight: FontWeight.w400,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          // ===== Ingatkan saya! & Lupa sandi? =====
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _rememberMe = !_rememberMe;
                                  });
                                },
                                behavior: HitTestBehavior.opaque,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: _rememberMe
                                            ? Colors.white
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: _rememberMe
                                          ? const Icon(
                                              Icons.check,
                                              size: 13,
                                              color: Color(0xFF0F172A),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Ingatkan saya!',
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFFB0B0B0),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const laman_lupa_sandi(),
                                    ),
                                  );
                                },
                                behavior: HitTestBehavior.opaque,
                                child: Text(
                                  'Lupa sandi?',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 28),

                          // ===== Tombol MASUK =====
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                      final email = _emailController.text.trim();
                                      final password =
                                          _passwordController.text.trim();

                                      setState(() => _isLoading = true);
                                      String? error;
                                      try {
                                        error = await FirebaseAuthService
                                            .instance
                                            .signInWithCampusEmail(
                                              email: email,
                                              password: password,
                                            );
                                      } catch (e) {
                                        error = 'Terjadi kesalahan: $e';
                                      } finally {
                                        if (mounted) {
                                          setState(() => _isLoading = false);
                                        }
                                      }
                                      if (!mounted) return;

                                      if (error != null) {
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                error,
                                                style: GoogleFonts.poppins(
                                                  color: Colors.white,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                              backgroundColor: const Color(
                                                0xFFD32F2F,
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          );
                                        return;
                                      }

                                      if (!FirebaseAuthService
                                          .instance
                                          .isFirebaseReady) {
                                        Navigator.pushAndRemoveUntil(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const laman_beranda(),
                                          ),
                                          (route) => false,
                                        );
                                        return;
                                      }
                                      Navigator.of(
                                        context,
                                      ).popUntil((route) => route.isFirst);
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF587DBD),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'MASUK',
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // ===== Tombol MASUK VIA LINK EMAIL (Passwordless) =====
                          SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: _isLoading
                                  ? null
                                  : _handleSendSignInEmailLink,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF93C5FD),
                                side: const BorderSide(
                                  color: Color(0xFF587DBD),
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.mark_email_read_outlined,
                                size: 19,
                              ),
                              label: Text(
                                'MASUK VIA LINK EMAIL',
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ),

                          const Spacer(flex: 3),

                          // ===== Divider Atau Masuk Dengan =====
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 0.8,
                                  color: const Color(0xFF4A4E58),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Text(
                                  'Atau Masuk Dengan',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: const Color(0xFF8E95A2),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 0.8,
                                  color: const Color(0xFF4A4E58),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // ===== Tombol Google =====
                          Center(
                            child: GestureDetector(
                              onTap: () {
                                // TODO: Aksi masuk dengan Google
                              },
                              child: Container(
                                width: 54,
                                height: 54,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(13),
                                child: Image.asset(
                                  'assets/images/google_logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),

                          const Spacer(flex: 5),

                          // ===== Footer Belum punya akun? Daftar =====
                          Center(
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const laman_daftar(),
                                  ),
                                );
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Text.rich(
                                TextSpan(
                                  text: 'Belum punya akun? ',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: const Color(0xFF8E8E93),
                                    fontWeight: FontWeight.w400,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Daftar',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
