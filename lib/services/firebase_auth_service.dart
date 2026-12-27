// ignore_for_file: camel_case_types

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:talkie/services/chat_store.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/services/notification_service.dart';
import 'package:talkie/services/user_session.dart';

class FirebaseAuthService {
  FirebaseAuthService._internal();
  static final FirebaseAuthService instance = FirebaseAuthService._internal();

  // Fallback login lokal hanya boleh aktif di development secara eksplisit:
  // flutter run --dart-define=TALKIE_ALLOW_LOCAL_AUTH_FALLBACK=true
  // Tidak pernah aktif pada release build.
  static const bool _allowLocalAuthFallback =
      bool.fromEnvironment('TALKIE_ALLOW_LOCAL_AUTH_FALLBACK') && !kReleaseMode;

  bool get isLocalAuthFallbackAllowed => _allowLocalAuthFallback;

  String? _pendingEmailForLink;
  String? get pendingEmailForLink => _pendingEmailForLink;

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  String? _activeUid;
  String? get activeUid => _activeUid;

  int _sessionGeneration = 0;
  String? _activationUid;
  int? _activationGeneration;
  Future<bool>? _activationFuture;

  bool get hasActiveSession {
    final uid = _activeUid;
    if (uid == null) return false;
    return _isCurrentFirebaseUser(uid);
  }

  bool _isCurrentFirebaseUser(String uid) {
    if (!isFirebaseReady) return false;
    try {
      return FirebaseAuth.instance.currentUser?.uid == uid;
    } catch (_) {
      return false;
    }
  }

  bool _isLocalSessionPreparedFor(User user) {
    final session = UserSession.instance;
    return session.firebaseUid == user.uid &&
        session.email.trim().isNotEmpty;
  }

  void _stopAndClearUserStores() {
    MenfessStore.instance.clearSessionState();
    ChatStore.instance.clearSessionState();
    NotificationService.instance.stopRealtimeSync();
    NotificationService.instance.resetSessionState();
  }

  void _resetActivationTracking() {
    _activationFuture = null;
    _activationUid = null;
    _activationGeneration = null;
  }

  Future<void> handleUnauthenticatedSession() async {
    _sessionGeneration++;
    _activeUid = null;
    _resetActivationTracking();
    _stopAndClearUserStores();
    UserSession.instance.clear();
  }

  Future<bool> activateAuthenticatedUser(User user) {
    final uid = user.uid;
    final inFlight = _activationFuture;
    if (inFlight != null &&
        _activationUid == uid &&
        _activationGeneration == _sessionGeneration &&
        _isCurrentFirebaseUser(uid)) {
      return inFlight;
    }
    if (inFlight != null) {
      _resetActivationTracking();
    }
    if (_activeUid == uid && _isCurrentFirebaseUser(uid)) {
      return Future<bool>.value(true);
    }

    final generation = ++_sessionGeneration;
    final future = _activateAuthenticatedUser(user, generation);
    _activationUid = uid;
    _activationGeneration = generation;
    _activationFuture = future;
    unawaited(
      future.then<void>(
        (_) {
          if (identical(_activationFuture, future)) {
            _resetActivationTracking();
          }
        },
        onError: (Object _) {
          if (identical(_activationFuture, future)) {
            _resetActivationTracking();
          }
        },
      ),
    );
    return future;
  }

  Future<bool> _activateAuthenticatedUser(User user, int generation) async {
    final uid = user.uid;
    if (!_isCurrentFirebaseUser(uid) || generation != _sessionGeneration) {
      return false;
    }

    final localPrepared = _isLocalSessionPreparedFor(user);
    if (_activeUid != uid) {
      _stopAndClearUserStores();
    }
    if (!localPrepared) {
      UserSession.instance.clear();
      await _restoreUserSession(user, generation);
      if (!_isCurrentFirebaseUser(uid) || generation != _sessionGeneration) {
        return false;
      }
    }
    if (UserSession.instance.email.trim().isEmpty) {
      return false;
    }

    _activeUid = uid;
    UserSession.instance.bindFirebaseUid(uid);

    unawaited(UserSession.instance.syncToDatabase(firebaseUid: uid));
    unawaited(MenfessStore.instance.fetchFromServer());
    unawaited(ChatStore.instance.fetchFromServer());
    MenfessStore.instance.startRealtimeSync();
    ChatStore.instance.startRealtimeSync();
    unawaited(_startNotificationSession(uid, generation));
    return true;
  }

  Future<void> _restoreUserSession(User user, int generation) async {
    final rawEmail = user.email?.trim() ?? '';
    if (rawEmail.isEmpty) return;
    final parsed = UserSession.parseCampusEmail(rawEmail);

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 4));
      if (!_isCurrentFirebaseUser(user.uid) ||
          generation != _sessionGeneration) {
        return;
      }
      if (doc.exists) {
        final data = doc.data()!;
        UserSession.instance.updateRole(
          email: data['email'] as String? ?? rawEmail,
          campusShortName:
              data['campusShortName'] as String? ?? parsed.shortName,
          campusFullName:
              data['campusFullName'] as String? ?? parsed.fullName,
          angkatan: data['angkatan'] as String? ?? parsed.angkatan,
          nimMasked: data['nimMasked'] as String? ?? parsed.nimMasked,
          syncToServer: false,
        );
        return;
      }
    } catch (e) {
      debugPrint('Firestore profile restore skipped: $e');
    }

    if (!_isCurrentFirebaseUser(user.uid) || generation != _sessionGeneration) {
      return;
    }
    if (parsed.isValid) {
      UserSession.instance.loginWithCampusEmail(rawEmail, syncToServer: false);
    }
  }

  Future<void> _startNotificationSession(String uid, int generation) async {
    final notificationService = NotificationService.instance;
    await notificationService.initialize();
    if (!_isCurrentFirebaseUser(uid) || generation != _sessionGeneration) {
      return;
    }
    unawaited(notificationService.syncTokenToServer());
    unawaited(notificationService.fetchFromServer());
    notificationService.startRealtimeSync();
  }

  Future<String?> _activateOrError(User? user) async {
    if (user == null) {
      return 'Gagal memulihkan sesi pengguna. Silakan coba lagi.';
    }
    final activated = await activateAuthenticatedUser(user);
    if (!activated) {
      return 'Gagal memulihkan sesi pengguna. Silakan coba lagi.';
    }
    return null;
  }

  /// Login akun kampus. Mengembalikan null jika berhasil, atau pesan error jika gagal.
  Future<String?> signInWithCampusEmail({
    required String email,
    required String password,
  }) async {
    final parsed = UserSession.parseCampusEmail(email);
    if (!parsed.isValid) {
      return parsed.errorMessage ??
          'Email harus menggunakan domain kampus (.ac.id)';
    }

    if (password.trim().isEmpty) {
      return 'Masukkan kata sandi terlebih dahulu!';
    }

    if (!isFirebaseReady) {
      if (!_allowLocalAuthFallback) {
        return 'Firebase Authentication belum terhubung. Login lokal dinonaktifkan pada build ini.';
      }
      UserSession.instance.loginWithCampusEmail(email);
      unawaited(MenfessStore.instance.fetchFromServer());
      unawaited(ChatStore.instance.fetchFromServer());
      return null;
    }

    try {
      final credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: email.trim().toLowerCase(),
            password: password,
          )
          .timeout(const Duration(seconds: 12));

      final firebaseUser = credential.user;
      if (firebaseUser != null) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(firebaseUser.uid)
              .get()
              .timeout(const Duration(seconds: 4));
          if (doc.exists) {
            final data = doc.data()!;
            UserSession.instance.updateRole(
              email: data['email'] as String? ?? email,
              campusShortName:
                  data['campusShortName'] as String? ?? parsed.shortName,
              campusFullName:
                  data['campusFullName'] as String? ?? parsed.fullName,
              angkatan: data['angkatan'] as String? ?? parsed.angkatan,
              nimMasked: data['nimMasked'] as String? ?? parsed.nimMasked,
              syncToServer: false,
            );
            UserSession.instance.bindFirebaseUid(firebaseUser.uid);
            return await _activateOrError(firebaseUser);
          }
        } catch (e) {
          debugPrint('Firestore profile read skipped: $e');
        }
      }

      UserSession.instance.loginWithCampusEmail(email, syncToServer: false);
      if (firebaseUser != null) {
        UserSession.instance.bindFirebaseUid(firebaseUser.uid);
      }
      return await _activateOrError(firebaseUser);
    } on TimeoutException {
      return 'Koneksi ke server autentikasi terlalu lama (timeout). Coba lagi.';
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e);
    } catch (e) {
      return 'Gagal masuk: $e';
    }
  }

  /// Daftar akun kampus baru + simpan role asal kampus & angkatan ke Firestore.
  Future<String?> registerWithCampusEmail({
    required String email,
    required String password,
    required CampusOption campus,
    required String angkatan,
  }) async {
    final parsed = UserSession.parseCampusEmail(email);
    if (!parsed.isValid) {
      return parsed.errorMessage ?? 'Wajib menggunakan email kampus (.ac.id)';
    }

    if (!isFirebaseReady) {
      if (!_allowLocalAuthFallback) {
        return 'Firebase Authentication belum terhubung. Pendaftaran lokal dinonaktifkan pada build ini.';
      }
      UserSession.instance.updateRole(
        email: email,
        campusShortName: campus.shortName,
        campusFullName: campus.fullName,
        angkatan: angkatan,
        nimMasked: parsed.nimMasked,
      );
      unawaited(MenfessStore.instance.fetchFromServer());
      unawaited(ChatStore.instance.fetchFromServer());
      return null;
    }

    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email.trim().toLowerCase(),
            password: password,
          )
          .timeout(const Duration(seconds: 12));

      final uid = credential.user?.uid;
      if (uid != null) {
        // Jalankan penulisan Firestore di background agar tidak memblokir tombol Daftar
        // bila Firestore belum aktif atau koneksi lambat; data utama tetap tersimpan ke Laravel MySQL.
        unawaited(
          FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .set({
                'email': email.trim().toLowerCase(),
                'campusShortName': campus.shortName,
                'campusFullName': campus.fullName,
                'angkatan': angkatan,
                'nimMasked': parsed.nimMasked,
                'roleLabel': "Mahasiswa ${campus.shortName} '$angkatan",
                'createdAt': FieldValue.serverTimestamp(),
              })
              .timeout(const Duration(seconds: 5))
              .catchError((Object e) {
                debugPrint('Firestore profile write skipped: $e');
              }),
        );
      }

      UserSession.instance.updateRole(
        email: email,
        campusShortName: campus.shortName,
        campusFullName: campus.fullName,
        angkatan: angkatan,
        nimMasked: parsed.nimMasked,
        syncToServer: false,
      );
      final firebaseUser = credential.user;
      if (firebaseUser != null) {
        UserSession.instance.bindFirebaseUid(firebaseUser.uid);
      }
      return await _activateOrError(firebaseUser);
    } on TimeoutException {
      return 'Koneksi ke server pendaftaran terlalu lama (timeout). Coba lagi.';
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e);
    } catch (e) {
      return 'Gagal mendaftar: $e';
    }
  }

  Future<void> restoreSession() async {
    if (!isFirebaseReady) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;
    await activateAuthenticatedUser(user);
  }

  Future<String?> sendPasswordResetEmail(String email) async {
    final parsed = UserSession.parseCampusEmail(email);
    if (!parsed.isValid) {
      return parsed.errorMessage ??
          'Gunakan email kampus (.ac.id) untuk reset sandi.';
    }
    if (!isFirebaseReady) {
      return 'Firebase belum terhubung. Cek konfigurasi Firebase.';
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.trim().toLowerCase(),
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e);
    } catch (e) {
      return 'Gagal mengirim email reset: $e';
    }
  }

  /// Kirim link masuk tanpa sandi (Passwordless Email Link) ke email kampus.
  Future<String?> sendSignInLinkToEmail({required String email}) async {
    final cleanEmail = email.trim().toLowerCase();
    final parsed = UserSession.parseCampusEmail(cleanEmail);
    if (!parsed.isValid) {
      return parsed.errorMessage ??
          'Email harus menggunakan domain kampus (.ac.id)';
    }

    if (!isFirebaseReady) {
      return 'Firebase belum terhubung. Cek konfigurasi Firebase.';
    }

    try {
      final redirectUrl = kIsWeb
          ? Uri.base.origin
          : 'https://talkie-9fdb2.firebaseapp.com';

      final actionCodeSettings = ActionCodeSettings(
        url: redirectUrl,
        handleCodeInApp: true,
        androidPackageName: 'com.example.talkie',
        androidInstallApp: true,
        iOSBundleId: 'com.example.talkie',
      );

      await FirebaseAuth.instance.sendSignInLinkToEmail(
        email: cleanEmail,
        actionCodeSettings: actionCodeSettings,
      );
      _pendingEmailForLink = cleanEmail;
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e);
    } catch (e) {
      return 'Gagal mengirim link masuk: $e';
    }
  }

  bool isSignInWithEmailLink(String link) {
    if (!isFirebaseReady) return false;
    return FirebaseAuth.instance.isSignInWithEmailLink(link);
  }

  /// Selesaikan login menggunakan Email Link dari inbox.
  Future<String?> signInWithEmailLink({
    required String email,
    required String emailLink,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final parsed = UserSession.parseCampusEmail(cleanEmail);
    if (!parsed.isValid) {
      return parsed.errorMessage ??
          'Email harus menggunakan domain kampus (.ac.id)';
    }

    if (!isFirebaseReady) {
      if (!_allowLocalAuthFallback) {
        return 'Firebase Authentication belum terhubung. Login lokal dinonaktifkan pada build ini.';
      }
      UserSession.instance.loginWithCampusEmail(cleanEmail);
      return null;
    }

    try {
      final credential = await FirebaseAuth.instance
          .signInWithEmailLink(
            email: cleanEmail,
            emailLink: emailLink.trim(),
          )
          .timeout(const Duration(seconds: 12));
      _pendingEmailForLink = null;

      final firebaseUser = credential.user;
      final uid = firebaseUser?.uid;
      if (uid != null) {
        try {
          final userDoc = FirebaseFirestore.instance.collection('users').doc(uid);
          final doc = await userDoc.get().timeout(const Duration(seconds: 4));
          if (doc.exists) {
            final data = doc.data()!;
            UserSession.instance.updateRole(
              email: data['email'] as String? ?? cleanEmail,
              campusShortName:
                  data['campusShortName'] as String? ?? parsed.shortName,
              campusFullName:
                  data['campusFullName'] as String? ?? parsed.fullName,
              angkatan: data['angkatan'] as String? ?? parsed.angkatan,
              nimMasked: data['nimMasked'] as String? ?? parsed.nimMasked,
              syncToServer: false,
            );
            UserSession.instance.bindFirebaseUid(uid);
            return await _activateOrError(firebaseUser);
          } else {
            unawaited(
              userDoc
                  .set({
                    'email': cleanEmail,
                    'campusShortName': parsed.shortName,
                    'campusFullName': parsed.fullName,
                    'angkatan': parsed.angkatan,
                    'nimMasked': parsed.nimMasked,
                    'roleLabel': "Mahasiswa ${parsed.shortName} '${parsed.angkatan}",
                    'createdAt': FieldValue.serverTimestamp(),
                  })
                  .timeout(const Duration(seconds: 5))
                  .catchError((Object e) {
                    debugPrint('Firestore email-link profile write skipped: $e');
                  }),
            );
          }
        } catch (e) {
          debugPrint('Firestore email-link profile read skipped: $e');
        }
      }

      UserSession.instance.loginWithCampusEmail(
        cleanEmail,
        syncToServer: false,
      );
      if (firebaseUser != null) {
        UserSession.instance.bindFirebaseUid(firebaseUser.uid);
      }
      return await _activateOrError(firebaseUser);
    } on TimeoutException {
      return 'Verifikasi link email terlalu lama (timeout). Coba lagi.';
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e);
    } catch (e) {
      return 'Gagal verifikasi link email: $e';
    }
  }

  Future<void> signOut() async {
    _sessionGeneration++;
    _activeUid = null;
    _resetActivationTracking();
    NotificationService.instance.stopRealtimeSync();
    try {
      await NotificationService.instance.detachFcmTokenForLogout();
    } catch (e) {
      debugPrint('FCM token detach skipped: $e');
    }

    try {
      if (isFirebaseReady) {
        await FirebaseAuth.instance.signOut();
      }
    } finally {
      _stopAndClearUserStores();
      UserSession.instance.clear();
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Akun email kampus belum terdaftar.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email kampus sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Provider Email/Password belum diaktifkan di Firebase Console (Authentication → Sign-in method).';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan lalu coba lagi.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      default:
        final msg = (e.message ?? '').trim();
        if (msg.isEmpty || msg.toLowerCase() == 'error') {
          return 'Autentikasi gagal (${e.code}). Pastikan Email/Password sudah aktif di Firebase Console.';
        }
        return '$msg (${e.code})';
    }
  }
}
