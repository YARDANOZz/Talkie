import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_login.dart';

class laman_sandi_baru extends StatefulWidget {
  const laman_sandi_baru({super.key});

  @override
  State<laman_sandi_baru> createState() => _laman_sandi_baruState();
}

class _laman_sandi_baruState extends State<laman_sandi_baru> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmNewPasswordController =
      TextEditingController();
  final bool _obscureNewPassword = true;
  final bool _obscureConfirmNewPassword = true;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    super.dispose();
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
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ===== Top Bar (Back Arrow + Title) =====
                          Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 8),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.arrow_back,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                  onPressed: () => Navigator.pop(context),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  'Sandi Baru',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Spacer(flex: 3),

                          // ===== Logo + Glow =====
                          Center(
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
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

                          // ===== Label Sandi Baru =====
                          Text(
                            'Sandi Baru',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // ===== Input Sandi Baru =====
                          Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              controller: _newPasswordController,
                              obscureText: _obscureNewPassword,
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
                                hintText: 'Masukkan sandi baru',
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

                          // ===== Label Konfirmasi Sandi Baru =====
                          Text(
                            'Konfirmasi Sandi Baru',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // ===== Input Konfirmasi Sandi Baru =====
                          Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              controller: _confirmNewPasswordController,
                              obscureText: _obscureConfirmNewPassword,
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
                                hintText: 'Masukkan sandi baru lagi',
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

                          const SizedBox(height: 28),

                          // ===== Tombol Atur Ulang Sandi =====
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: () {
                                final newPassword = _newPasswordController.text
                                    .trim();
                                final confirmNewPassword =
                                    _confirmNewPasswordController.text.trim();

                                if (newPassword.isEmpty ||
                                    confirmNewPassword.isEmpty) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Kolom harus terisi!',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                          ),
                                        ),
                                        backgroundColor: const Color(
                                          0xFFD32F2F,
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  return;
                                }

                                if (newPassword != confirmNewPassword) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Konfirmasi sandi tidak sesuai!',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                          ),
                                        ),
                                        backgroundColor: const Color(
                                          0xFFD32F2F,
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  return;
                                }

                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Selamat, sandi anda sudah berubah!',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                        ),
                                      ),
                                      backgroundColor: const Color(0xFF388E3C),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );

                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const laman_login(),
                                  ),
                                  (route) => false,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF587DBD),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Atur Ulang Sandi',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),

                          const Spacer(flex: 8),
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
