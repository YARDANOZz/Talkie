// ignore_for_file: camel_case_types

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:talkie/services/user_session.dart';

class FirebaseAuthService {
  FirebaseAuthService._internal();
  static final FirebaseAuthService instance = FirebaseAuthService._internal();

  String? _pendingEmailForLink;
  String? get pendingEmailForLink => _pendingEmailForLink;

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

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
      UserSession.instance.loginWithCampusEmail(email);
      return null;
    }

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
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
          );
          return null;
        }
      }

      UserSession.instance.loginWithCampusEmail(email);
      return null;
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
      UserSession.instance.updateRole(
        email: email,
        campusShortName: campus.shortName,
        campusFullName: campus.fullName,
        angkatan: angkatan,
        nimMasked: parsed.nimMasked,
      );
      return null;
    }

    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email.trim().toLowerCase(),
            password: password,
          );

      final uid = credential.user?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'email': email.trim().toLowerCase(),
          'campusShortName': campus.shortName,
          'campusFullName': campus.fullName,
          'angkatan': angkatan,
          'nimMasked': parsed.nimMasked,
          'roleLabel': "Mahasiswa ${campus.shortName} '$angkatan",
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      UserSession.instance.updateRole(
        email: email,
        campusShortName: campus.shortName,
        campusFullName: campus.fullName,
        angkatan: angkatan,
        nimMasked: parsed.nimMasked,
      );
      return null;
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

    final parsed = UserSession.parseCampusEmail(user.email!);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        UserSession.instance.updateRole(
          email: data['email'] as String? ?? user.email!,
          campusShortName:
              data['campusShortName'] as String? ?? parsed.shortName,
          campusFullName:
              data['campusFullName'] as String? ?? parsed.fullName,
          angkatan: data['angkatan'] as String? ?? parsed.angkatan,
          nimMasked: data['nimMasked'] as String? ?? parsed.nimMasked,
        );
        return;
      }
    } catch (_) {}

    if (parsed.isValid) {
      UserSession.instance.loginWithCampusEmail(user.email!);
    }
  }

  Future<String?> sendPasswordResetEmail(String email) async {
    final parsed = UserSession.parseCampusEmail(email);
    if (!parsed.isValid) {
      return parsed.errorMessage ??
          'Gunakan email kampus (.ac.id) untuk reset sandi.';
    }
    if (!isFirebaseReady) return null;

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
      UserSession.instance.loginWithCampusEmail(cleanEmail);
      return null;
    }

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailLink(
        email: cleanEmail,
        emailLink: emailLink.trim(),
      );
      _pendingEmailForLink = null;

      final uid = credential.user?.uid;
      if (uid != null) {
        final userDoc = FirebaseFirestore.instance.collection('users').doc(uid);
        final doc = await userDoc.get();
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
          );
          return null;
        } else {
          // Buat profil role otomatis untuk user baru yang login via Email Link
          await userDoc.set({
            'email': cleanEmail,
            'campusShortName': parsed.shortName,
            'campusFullName': parsed.fullName,
            'angkatan': parsed.angkatan,
            'nimMasked': parsed.nimMasked,
            'roleLabel': "Mahasiswa ${parsed.shortName} '${parsed.angkatan}",
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      UserSession.instance.loginWithCampusEmail(cleanEmail);
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e);
    } catch (e) {
      return 'Gagal verifikasi link email: $e';
    }
  }

  Future<void> signOut() async {
    if (isFirebaseReady) {
      await FirebaseAuth.instance.signOut();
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
