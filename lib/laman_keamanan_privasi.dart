// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_blokir_kata_kunci.dart';
import 'package:talkie/laman_daftar_akun_diblokir.dart';
import 'package:talkie/laman_filter_komentar.dart';
import 'package:talkie/services/user_session.dart';
import 'package:talkie/laman_izin_dm.dart';

class laman_keamanan_privasi extends StatefulWidget {
  const laman_keamanan_privasi({super.key});

  @override
  State<laman_keamanan_privasi> createState() => _laman_keamanan_privasiState();
}

class _laman_keamanan_privasiState extends State<laman_keamanan_privasi> {
  bool _strictAnonymousMode = false;
  bool _hideMenfessOnProfile = false;
  bool _hideStudentBadge = false;
  bool _showOnlineStatus = false;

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
                    'Keamanan & Privasi',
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
              // Top Banner: Privasi Akun & Identitas
              Container(
                padding: const EdgeInsets.all(16),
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
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFF162544),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.shield_outlined,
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
                            'Privasi Akun & Identitas',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Atur hak akses, perlindungan identitas anonim, serta interaksi pesan & menfess Anda.',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF94A3B8),
                              fontSize: 11.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Section 1 Header: PRIVASI ANONIM & IDENTITAS
              Text(
                'PRIVASI ANONIM & IDENTITAS',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                  letterSpacing: 0.8,
                ),
              ),

              const SizedBox(height: 12),

              // Mode Anonim Ketat
              _buildToggleCard(
                title: 'Mode Anonim Ketat',
                subtitle: 'Sembunyikan tanda aktivasi & ID perangkat',
                value: _strictAnonymousMode,
                onChanged: (val) => setState(() => _strictAnonymousMode = val),
              ),

              const SizedBox(height: 10),

              // Sembunyikan Menfess di Profil
              _buildToggleCard(
                title: 'Sembunyikan Menfess di Profil',
                subtitle: 'Riwayat kiriman tidak dapat dilihat oleh siapapun',
                value: _hideMenfessOnProfile,
                onChanged: (val) => setState(() => _hideMenfessOnProfile = val),
              ),

              const SizedBox(height: 10),

              // Sembunyikan Badge Mahasiswa
              _buildToggleCard(
                title: 'Sembunyikan Badge Mahasiswa',
                subtitle:
                    'Sembunyikan info "${UserSession.instance.roleLabel}" saat menfess',
                value: _hideStudentBadge,
                onChanged: (val) => setState(() => _hideStudentBadge = val),
              ),

              const SizedBox(height: 10),

              // Tampilkan Status Online
              _buildToggleCard(
                title: 'Tampilkan Status Online',
                subtitle: 'Izinkan pengguna lain melihat saat Anda aktif',
                value: _showOnlineStatus,
                onChanged: (val) => setState(() => _showOnlineStatus = val),
              ),

              const SizedBox(height: 26),

              // Section 2 Header: INTERAKSI, PESAN & FILTER
              Text(
                'INTERAKSI, PESAN & FILTER',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                  letterSpacing: 0.8,
                ),
              ),

              const SizedBox(height: 12),

              // Izin Pesan Langsung (DM)
              _buildActionCard(
                title: 'Izin Pesan Langsung\n(DM)',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const laman_izin_dm(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Filter Komentar
              _buildActionCard(
                title: 'Filter\nKomentar',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const laman_filter_komentar(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Blokir Kata Kunci Tertentu
              _buildActionCard(
                title: 'Blokir Kata Kunci\nTertentu',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const laman_blokir_kata_kunci(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Daftar Akun Diblokir
              _buildActionCard(
                title: 'Daftar Akun\nDiblokir',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const laman_daftar_akun_diblokir(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1523),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF64748B),
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => onChanged(!value),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? const Color(0xFF2563EB) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: value
                      ? const Color(0xFF2563EB)
                      : const Color(0xFF334155),
                  width: 1.5,
                ),
              ),
              child: value
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1523),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1D283C), width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                height: 1.3,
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
    );
  }
}
