import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_beranda.dart';
import 'package:talkie/laman_login.dart';
import 'package:talkie/services/firebase_auth_service.dart';

class laman_pengantar extends StatefulWidget {
  const laman_pengantar({super.key});

  @override
  State<laman_pengantar> createState() => _laman_pengantarState();
}

class _laman_pengantarState extends State<laman_pengantar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIncomingEmailLink();
    });
  }

  Future<void> _checkIncomingEmailLink() async {
    if (!kIsWeb || !mounted) return;
    final currentUrl = Uri.base.toString();
    if (!FirebaseAuthService.instance.isSignInWithEmailLink(currentUrl)) return;

    final emailCtrl = TextEditingController(
      text: FirebaseAuthService.instance.pendingEmailForLink ?? '',
    );

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool isVerifying = false;
        String? errorText;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: const Color(0xFF0F1523),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFF1E293B)),
            ),
            title: Text(
              'Konfirmasi Email Kampus',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Masukkan kembali email kampus kamu untuk menyelesaikan masuk tanpa sandi:',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF94A3B8),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'contoh.250121021@unimal.ac.id',
                    hintStyle: GoogleFonts.poppins(
                      color: const Color(0xFF64748B),
                      fontSize: 12.5,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF131A28),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF222E42)),
                    ),
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorText!,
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
                onPressed: isVerifying ? null : () => Navigator.pop(ctx),
                child: Text(
                  'Batal',
                  style: GoogleFonts.poppins(color: const Color(0xFF94A3B8)),
                ),
              ),
              ElevatedButton(
                onPressed: isVerifying
                    ? null
                    : () async {
                        setDialogState(() {
                          isVerifying = true;
                          errorText = null;
                        });
                        final err = await FirebaseAuthService.instance
                            .signInWithEmailLink(
                              email: emailCtrl.text,
                              emailLink: currentUrl,
                            );
                        if (!ctx.mounted) return;
                        if (err != null) {
                          setDialogState(() {
                            isVerifying = false;
                            errorText = err;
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
                child: isVerifying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Masuk',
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
            stops: [0.0, 0.38],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const Spacer(flex: 7),

                // ===== Logo + glow =====
                Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // glow di belakang logo
                    Container(
                      width: 240,
                      height: 70,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55587DBD),
                            blurRadius: 80,
                            spreadRadius: 7,
                          ),
                        ],
                      ),
                    ),
                    // ===== Logo + glow =====
                    Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        Text(
                          'TalKIe',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 56,
                            fontWeight: FontWeight.w400,
                            color: const Color(0xFF587DBD),
                          ),
                        ),
                        // glow di belakang logo
                        Container(
                          width: 300,
                          height: 190,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [Color(0x33587DBD), Color(0x00587DBD)],
                              stops: [0.0, 1.0],
                            ),
                          ),
                        ),
                        // logo dari gambar
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: 55.0,
                            left: 180.0,
                          ),
                          child: Image.asset(
                            'assets/images/logo_chat.png',
                            width: 33,
                            height: 27,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // ===== Tagline =====
                Transform.translate(
                  offset: const Offset(0, -40),
                  child: Text(
                    'Bagikan pendapat Anda secara anonim!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.bitter(
                      fontSize: 16,
                      color: const Color(0xFF7A7A7A),
                    ),
                  ),
                ),

                const SizedBox(height: 50),

                // ===== Tombol MULAI =====
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const laman_login(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF587DBD),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'MULAI',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                const Spacer(flex: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
