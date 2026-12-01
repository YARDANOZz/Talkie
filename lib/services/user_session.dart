// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';

class CampusOption {
  final String shortName;
  final String fullName;
  final String domain;

  const CampusOption({
    required this.shortName,
    required this.fullName,
    required this.domain,
  });
}

class CampusEmailParseResult {
  final bool isValid;
  final String? errorMessage;
  final String shortName;
  final String fullName;
  final String angkatan;
  final String nimMasked;

  const CampusEmailParseResult({
    required this.isValid,
    this.errorMessage,
    this.shortName = 'Unimal',
    this.fullName = 'Universitas Malikussaleh',
    this.angkatan = '25',
    this.nimMasked = '250121***',
  });
}

class UserSession extends ChangeNotifier {
  UserSession._internal();
  static final UserSession instance = UserSession._internal();

  static const List<CampusOption> supportedCampuses = [
    CampusOption(
      shortName: 'Unimal',
      fullName: 'Universitas Malikussaleh',
      domain: 'unimal.ac.id',
    ),
    CampusOption(
      shortName: 'USK',
      fullName: 'Universitas Syiah Kuala',
      domain: 'usk.ac.id',
    ),
    CampusOption(
      shortName: 'UI',
      fullName: 'Universitas Indonesia',
      domain: 'ui.ac.id',
    ),
    CampusOption(
      shortName: 'ITB',
      fullName: 'Institut Teknologi Bandung',
      domain: 'itb.ac.id',
    ),
    CampusOption(
      shortName: 'UGM',
      fullName: 'Universitas Gadjah Mada',
      domain: 'ugm.ac.id',
    ),
    CampusOption(
      shortName: 'ITS',
      fullName: 'Institut Teknologi Sepuluh Nopember',
      domain: 'its.ac.id',
    ),
    CampusOption(
      shortName: 'USU',
      fullName: 'Universitas Sumatera Utara',
      domain: 'usu.ac.id',
    ),
    CampusOption(
      shortName: 'UB',
      fullName: 'Universitas Brawijaya',
      domain: 'ub.ac.id',
    ),
    CampusOption(
      shortName: 'Undip',
      fullName: 'Universitas Diponegoro',
      domain: 'undip.ac.id',
    ),
    CampusOption(
      shortName: 'Unpad',
      fullName: 'Universitas Padjadjaran',
      domain: 'unpad.ac.id',
    ),
  ];

  static const List<String> angkatanOptions = [
    '20',
    '21',
    '22',
    '23',
    '24',
    '25',
    '26',
  ];

  String _email = 'contoh.250121021@unimal.ac.id';
  String _campusShortName = 'Unimal';
  String _campusFullName = 'Universitas Malikussaleh';
  String _angkatan = '25';
  String _nimMasked = '250121***';

  String get email => _email;
  String get campusShortName => _campusShortName;
  String get campusFullName => _campusFullName;
  String get angkatan => _angkatan;
  String get nimMasked => _nimMasked;

  /// Label role yang ditampilkan di profil & badge, contoh: "Mahasiswa Unimal '25"
  String get roleLabel => "Mahasiswa $_campusShortName '$_angkatan";

  /// Validasi dan ekstrak asal kampus + angkatan dari email kampus (.ac.id / .edu)
  static CampusEmailParseResult parseCampusEmail(String rawEmail) {
    final email = rawEmail.trim().toLowerCase();
    if (email.isEmpty || !email.contains('@')) {
      return const CampusEmailParseResult(
        isValid: false,
        errorMessage:
            'Masukkan email kampus yang valid (contoh: nama.250121021@unimal.ac.id)',
      );
    }

    final parts = email.split('@');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return const CampusEmailParseResult(
        isValid: false,
        errorMessage: 'Format email tidak valid.',
      );
    }

    final localPart = parts[0];
    final domain = parts[1];

    // Hanya izinkan email kampus (.ac.id atau .edu)
    final isCampusDomain = domain.endsWith('.ac.id') || domain.endsWith('.edu');
    if (!isCampusDomain) {
      return const CampusEmailParseResult(
        isValid: false,
        errorMessage:
            'Hanya akun email kampus (.ac.id) yang bisa masuk, contoh: contoh.250121021@unimal.ac.id',
      );
    }

    // Cocokkan dengan daftar kampus terkenal (mendukung subdomain seperti mhs.unimal.ac.id)
    CampusOption? matchedCampus;
    for (final campus in supportedCampuses) {
      if (domain == campus.domain || domain.endsWith('.${campus.domain}')) {
        matchedCampus = campus;
        break;
      }
    }

    String shortName;
    String fullName;
    if (matchedCampus != null) {
      shortName = matchedCampus.shortName;
      fullName = matchedCampus.fullName;
    } else {
      // Fallback untuk kampus .ac.id lain: ambil segment sebelum .ac.id
      final cleanDomain = domain
          .replaceAll('.ac.id', '')
          .replaceAll('.edu', '');
      final segments = cleanDomain.split('.');
      final campusKey = segments.last;
      shortName = campusKey.isNotEmpty
          ? '${campusKey[0].toUpperCase()}${campusKey.substring(1)}'
          : 'Kampus';
      fullName = 'Universitas $shortName';
    }

    // Ekstrak angkatan dari NIM pada local-part email (contoh: contoh.250121021 -> '25)
    String angkatan = '25';
    String nimMasked = '250121***';
    final nimMatch = RegExp(r'(\d{6,12})').firstMatch(localPart);
    if (nimMatch != null) {
      final nim = nimMatch.group(1)!;
      final prefix2 = nim.substring(0, 2);
      final yearNum = int.tryParse(prefix2);
      if (yearNum != null && yearNum >= 15 && yearNum <= 30) {
        angkatan = prefix2;
      }
      nimMasked = nim.length > 6
          ? '${nim.substring(0, 6)}***'
          : '${nim.substring(0, 2)}***';
    } else {
      final twoDigitMatch = RegExp(r'(?:^|\D)(2[0-9])(?:\D|$)').firstMatch(
        localPart,
      );
      if (twoDigitMatch != null) {
        angkatan = twoDigitMatch.group(1)!;
      }
    }

    return CampusEmailParseResult(
      isValid: true,
      shortName: shortName,
      fullName: fullName,
      angkatan: angkatan,
      nimMasked: nimMasked,
    );
  }

  /// Login dengan email kampus, otomatis mengisi role asal kampus & angkatan
  CampusEmailParseResult loginWithCampusEmail(String rawEmail) {
    final parsed = parseCampusEmail(rawEmail);
    if (!parsed.isValid) return parsed;

    _email = rawEmail.trim().toLowerCase();
    _campusShortName = parsed.shortName;
    _campusFullName = parsed.fullName;
    _angkatan = parsed.angkatan;
    _nimMasked = parsed.nimMasked;
    notifyListeners();
    return parsed;
  }

  /// Update role manual (asal kampus & angkatan) dari form daftar atau edit profil
  void updateRole({
    String? email,
    required String campusShortName,
    required String campusFullName,
    required String angkatan,
    String? nimMasked,
  }) {
    if (email != null && email.trim().isNotEmpty) {
      _email = email.trim().toLowerCase();
    }
    _campusShortName = campusShortName.trim();
    _campusFullName = campusFullName.trim();
    _angkatan = angkatan.trim();
    if (nimMasked != null && nimMasked.trim().isNotEmpty) {
      _nimMasked = nimMasked.trim();
    }
    notifyListeners();
  }
}
