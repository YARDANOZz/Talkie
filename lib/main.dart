import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:talkie/auth_gate.dart';
import 'package:talkie/firebase_options.dart';
import 'package:talkie/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final options = DefaultFirebaseOptions.currentPlatform;
  if (!options.apiKey.startsWith('ISI_')) {
    try {
      await Firebase.initializeApp(options: options);
      FirebaseMessaging.onBackgroundMessage(
        talkieFirebaseMessagingBackgroundHandler,
      );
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
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: NotificationService.messengerKey,
      home: const AuthGate(),
    );
  }
}
