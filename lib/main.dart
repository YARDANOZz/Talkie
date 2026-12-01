import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:talkie/firebase_options.dart';
import 'package:talkie/laman_pengantar.dart';
import 'package:talkie/services/firebase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final options = DefaultFirebaseOptions.currentPlatform;
  if (!options.apiKey.startsWith('ISI_')) {
    try {
      await Firebase.initializeApp(options: options);
      await FirebaseAuthService.instance.restoreSession();
    } catch (e) {
      debugPrint('Firebase initialization error: $e');
    }
  } else {
    debugPrint(
      'Firebase belum dikonfigurasi. Isi lib/firebase_options.dart atau jalankan flutterfire configure.',
    );
  }

  runApp(const talkie());
}

class talkie extends StatelessWidget {
  const talkie({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: laman_pengantar(),
    );
  }
}
