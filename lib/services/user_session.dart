// ignore_for_file: camel_case_types

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:talkie/services/api_config.dart';
import 'package:talkie/services/database_api_service.dart';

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

  String _email = '';
  String _campusShortName = '';
  String _campusFullName = '';
  String _angkatan = '';
  String _nimMasked = '';
  String? _firebaseUid;
  String? _displayName;
  String? _handle;
  String? _bio;
  String? _avatarUrl;
  Uint8List? _localAvatarBytes;
  int _followersCount = 0;
  int _followingCount = 0;
  int _friendsCount = 0;

  String get email => _email;
  String? get firebaseUid => _firebaseUid;
  String get campusShortName => _campusShortName;
  String get campusFullName => _campusFullName;
  String get angkatan => _angkatan;
  String get nimMasked => _nimMasked;
  String? get rawAvatarUrl => _avatarUrl;
  String? get avatarUrl => ApiConfig.resolveMediaUrl(_avatarUrl);
  Uint8List? get localAvatarBytes => _localAvatarBytes;
  int get followersCount => _followersCount;
  int get followingCount => _followingCount;
  int get friendsCount => _friendsCount;

  String get _defaultDisplayName {
    final local = _email.split('@').first;
    final clean = local.replaceAll(RegExp(r'\.?\d+'), '').trim();
    if (clean.isNotEmpty) return clean;
    return local.isNotEmpty ? local : 'Mahasiswa';
  }

  /// Nama tampilan user (dari edit profil atau default email kampus)
  String get displayName =>
      (_displayName != null && _displayName!.trim().isNotEmpty)
          ? _displayName!.trim()
          : _defaultDisplayName;

  /// Handle publik dari user (selalu diawali @)
  String get handle {
    if (_handle != null && _handle!.trim().isNotEmpty) {
      final clean = _handle!.trim();
      return clean.startsWith('@') ? clean : '@$clean';
    }
    return '@$displayName';
  }

  /// Username tanpa @ untuk field input Edit Profil
  String get usernameWithoutAt =>
      handle.startsWith('@') ? handle.substring(1) : handle;

  /// Bio / status mahasiswa
  String get bio => (_bio != null && _bio!.trim().isNotEmpty)
      ? _bio!.trim()
      : '$roleLabel | Ruang aman curhat mahasiswa';

  /// Inisial 2 huruf untuk avatar
  String get avatarInitials {
    final name = displayName.toUpperCase();
    if (name.length >= 2) return name.substring(0, 2);
    if (name.isNotEmpty) return name;
    return 'TK';
  }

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
  CampusEmailParseResult loginWithCampusEmail(
    String rawEmail, {
    bool syncToServer = true,
  }) {
    final parsed = parseCampusEmail(rawEmail);
    if (!parsed.isValid) return parsed;

    _email = rawEmail.trim().toLowerCase();
    _campusShortName = parsed.shortName;
    _campusFullName = parsed.fullName;
    _angkatan = parsed.angkatan;
    _nimMasked = parsed.nimMasked;
    _displayName = null;
    _handle = null;
    _bio = null;
    _avatarUrl = null;
    _localAvatarBytes = null;
    _followersCount = 0;
    _followingCount = 0;
    _friendsCount = 0;
    notifyListeners();
    if (syncToServer) {
      unawaited(syncToDatabase());
    }
    return parsed;
  }

  /// Update role manual (asal kampus & angkatan) dari form daftar atau edit profil
  void updateRole({
    String? email,
    required String campusShortName,
    required String campusFullName,
    required String angkatan,
    String? nimMasked,
    bool syncToServer = true,
  }) {
    if (email != null && email.trim().isNotEmpty) {
      final cleanNew = email.trim().toLowerCase();
      if (cleanNew != _email) {
        _displayName = null;
        _handle = null;
        _bio = null;
        _avatarUrl = null;
        _localAvatarBytes = null;
        _followersCount = 0;
        _followingCount = 0;
        _friendsCount = 0;
      }
      _email = cleanNew;
    }
    _campusShortName = campusShortName.trim();
    _campusFullName = campusFullName.trim();
    _angkatan = angkatan.trim();
    if (nimMasked != null && nimMasked.trim().isNotEmpty) {
      _nimMasked = nimMasked.trim();
    }
    notifyListeners();
    if (syncToServer) {
      unawaited(syncToDatabase());
    }
  }

  void bindFirebaseUid(String? uid) {
    final clean = uid?.trim();
    final next = (clean == null || clean.isEmpty) ? null : clean;
    if (_firebaseUid == next) return;
    _firebaseUid = next;
    notifyListeners();
  }

  void clear() {
    _email = '';
    _campusShortName = '';
    _campusFullName = '';
    _angkatan = '';
    _nimMasked = '';
    _firebaseUid = null;
    _displayName = null;
    _handle = null;
    _bio = null;
    _avatarUrl = null;
    _localAvatarBytes = null;
    _followersCount = 0;
    _followingCount = 0;
    _friendsCount = 0;
    notifyListeners();
  }

  void setLocalAvatarBytes(Uint8List? bytes) {
    _localAvatarBytes = bytes;
    notifyListeners();
  }

  void updateFollowCounts({
    int? followersCount,
    int? followingCount,
    int? friendsCount,
  }) {
    if (followersCount != null) _followersCount = followersCount;
    if (followingCount != null) _followingCount = followingCount;
    if (friendsCount != null) _friendsCount = friendsCount;
    notifyListeners();
  }

  /// Update profil lokal langsung dari Edit Profil
  void updateProfileLocally({
    required String displayName,
    required String handle,
    required String bio,
    String? email,
    String? avatarUrl,
    Uint8List? localAvatarBytes,
  }) {
    final cleanHandle = handle.trim().replaceFirst(RegExp(r'^@+'), '');
    _displayName = displayName.trim();
    _handle = cleanHandle.isNotEmpty ? '@$cleanHandle' : null;
    _bio = bio.trim();
    if (email != null && email.trim().isNotEmpty) {
      _email = email.trim().toLowerCase();
    }
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      _avatarUrl = avatarUrl.trim();
    }
    if (localAvatarBytes != null) {
      _localAvatarBytes = localAvatarBytes;
    }
    notifyListeners();
  }

  /// Terapkan data user terbaru dari server Laravel MySQL
  void applyRemoteUser(Map<String, dynamic> data) {
    final remoteEmail = data['email'] as String?;
    if (remoteEmail != null && remoteEmail.isNotEmpty) {
      _email = remoteEmail.trim().toLowerCase();
    }
    final shortName = data['campus_short_name'] as String?;
    if (shortName != null && shortName.isNotEmpty) {
      _campusShortName = shortName;
    }
    final fullName = data['campus_full_name'] as String?;
    if (fullName != null && fullName.isNotEmpty) {
      _campusFullName = fullName;
    }
    final remoteAngkatan = data['angkatan'] as String?;
    if (remoteAngkatan != null && remoteAngkatan.isNotEmpty) {
      _angkatan = remoteAngkatan;
    }
    final remoteNim = data['nim_masked'] as String?;
    if (remoteNim != null && remoteNim.isNotEmpty) {
      _nimMasked = remoteNim;
    }

    final remoteName = data['display_name'] as String?;
    if (remoteName != null && remoteName.trim().isNotEmpty) {
      _displayName = remoteName.trim();
    }
    final remoteHandle = data['handle'] as String?;
    if (remoteHandle != null && remoteHandle.trim().isNotEmpty) {
      final clean = remoteHandle.trim();
      _handle = clean.startsWith('@') ? clean : '@$clean';
    }
    final remoteBio = data['bio'] as String?;
    if (remoteBio != null && remoteBio.trim().isNotEmpty) {
      _bio = remoteBio.trim();
    }
    final remoteAvatar = data['avatar_url'] as String?;
    if (remoteAvatar != null && remoteAvatar.trim().isNotEmpty) {
      _avatarUrl = remoteAvatar.trim();
    }
    if (data['followers_count'] != null) {
      _followersCount = (data['followers_count'] as num).toInt();
    }
    if (data['following_count'] != null) {
      _followingCount = (data['following_count'] as num).toInt();
    }
    if (data['friends_count'] != null) {
      _friendsCount = (data['friends_count'] as num).toInt();
    }
    notifyListeners();
  }

  Future<void> syncToDatabase({String? firebaseUid}) async {
    await DatabaseApiService.instance.syncUser(
      email: _email,
      firebaseUid: firebaseUid,
      handle: handle,
      displayName: displayName,
      bio: _bio,
      avatarUrl: _avatarUrl,
      campusShortName: _campusShortName,
      campusFullName: _campusFullName,
      angkatan: _angkatan,
      nimMasked: _nimMasked,
      roleLabel: roleLabel,
    );
  }
}
