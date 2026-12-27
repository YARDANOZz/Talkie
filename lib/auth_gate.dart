// ignore_for_file: camel_case_types

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/laman_beranda.dart';
import 'package:talkie/laman_pengantar.dart';
import 'package:talkie/services/firebase_auth_service.dart';

enum _AuthGateStatus { restoring, authenticated, unauthenticated }

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  _AuthGateStatus _status = _AuthGateStatus.restoring;
  StreamSubscription<User?>? _authSubscription;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    final authService = FirebaseAuthService.instance;
    if (!authService.isFirebaseReady) {
      await authService.handleUnauthenticatedSession();
      if (!mounted) return;
      setState(() => _status = _AuthGateStatus.unauthenticated);
      return;
    }

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      _onAuthStateChanged,
      onError: (Object error, StackTrace stackTrace) async {
        debugPrint('Talkie AuthGate stream error: $error');
        final generation = ++_generation;
        await FirebaseAuthService.instance.handleUnauthenticatedSession();
        if (!mounted || generation != _generation) return;
        setState(() => _status = _AuthGateStatus.unauthenticated);
        _popPushedRoutes();
      },
    );
  }

  Future<void> _onAuthStateChanged(User? user) async {
    final generation = ++_generation;

    if (user == null) {
      await FirebaseAuthService.instance.handleUnauthenticatedSession();
      if (!mounted || generation != _generation) return;
      setState(() => _status = _AuthGateStatus.unauthenticated);
      _popPushedRoutes();
      return;
    }

    if (mounted) {
      setState(() => _status = _AuthGateStatus.restoring);
    }

    final activated = await FirebaseAuthService.instance
        .activateAuthenticatedUser(user);
    if (!mounted || generation != _generation) return;

    if (activated) {
      setState(() => _status = _AuthGateStatus.authenticated);
    } else {
      debugPrint(
        'Talkie AuthGate: sesi Firebase aktif tetapi profil tidak dapat dipulihkan.',
      );
      setState(() => _status = _AuthGateStatus.unauthenticated);
    }
    _popPushedRoutes();
  }

  void _popPushedRoutes() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.maybeOf(context)?.popUntil((route) => route.isFirst);
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_status == _AuthGateStatus.restoring) {
      return Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TalKIe',
                style: GoogleFonts.robotoSlab(
                  fontSize: 46,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF587DBD),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 22),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Color(0xFF587DBD),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_status == _AuthGateStatus.authenticated) {
      return const laman_beranda();
    }
    return const laman_pengantar();
  }
}
