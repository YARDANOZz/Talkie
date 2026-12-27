// ignore_for_file: camel_case_types

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:talkie/services/database_api_service.dart';

class TalkieNotification {
  final int id;
  final String recipientEmail;
  final String? actorEmail;
  final String actorName;
  final String? actorAvatarUrl;
  final String type; // message, friend_post, like, comment, follow, follow_back
  final String title;
  final String body;
  final String? relatedPostId;
  final String? relatedChatId;
  bool isRead;
  final String timeAgo;

  TalkieNotification({
    required this.id,
    required this.recipientEmail,
    this.actorEmail,
    required this.actorName,
    this.actorAvatarUrl,
    required this.type,
    required this.title,
    required this.body,
    this.relatedPostId,
    this.relatedChatId,
    this.isRead = false,
    this.timeAgo = 'Baru saja',
  });

  factory TalkieNotification.fromJson(Map<String, dynamic> map) {
    return TalkieNotification(
      id: (map['id'] as num?)?.toInt() ?? 0,
      recipientEmail: map['recipient_email'] as String? ?? '',
      actorEmail: map['actor_email'] as String?,
      actorName: map['actor_name'] as String? ?? 'Pengguna Talkie',
      actorAvatarUrl: map['actor_avatar_url'] as String?,
      type: map['type'] as String? ?? 'message',
      title: map['title'] as String? ?? 'Notifikasi Baru',
      body: map['body'] as String? ?? '',
      relatedPostId: map['related_post_id'] as String?,
      relatedChatId: map['related_chat_id'] as String?,
      isRead: map['is_read'] as bool? ?? false,
      timeAgo: map['time_ago'] as String? ?? 'Baru saja',
    );
  }
}

@pragma('vm:entry-point')
Future<void> talkieFirebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
  debugPrint('FCM background message: ${message.messageId}');
}

class NotificationService extends ChangeNotifier {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final List<TalkieNotification> _items = [];
  int _unreadCount = 0;
  final Set<int> _shownPopupIds = {};
  Timer? _pollTimer;
  String? _fcmToken;
  bool _initialized = false;
  int _sessionGeneration = 0;
  int _fetchGeneration = 0;
  int _mutationVersion = 0;

  List<TalkieNotification> get items => List.unmodifiable(_items);
  int get unreadCount => _unreadCount;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _initLocalNotifications();
    await _initFirebaseMessaging();
  }

  Future<void> _initLocalNotifications() async {
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _localNotifications.initialize(settings: initSettings);

      const channel = AndroidNotificationChannel(
        'talkie_social_channel',
        'Notifikasi Sosial Talkie',
        description: 'Pesan masuk, postingan teman, suka, dan pengikut baru',
        importance: Importance.high,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    } catch (e) {
      debugPrint('Local notifications init skipped: $e');
    }
  }

  Future<void> _initFirebaseMessaging() async {
    if (Firebase.apps.isEmpty) return;

    try {
      final messaging = FirebaseMessaging.instance;

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        _fcmToken = token;
        unawaited(syncTokenToServer());
      }

      messaging.onTokenRefresh.listen((newToken) {
        if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null) {
          return;
        }
        _fcmToken = newToken;
        unawaited(syncTokenToServer());
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ??
            (message.data['title'] as String?) ??
            'Talkie';
        final body = message.notification?.body ??
            (message.data['body'] as String?) ??
            'Ada aktivitas baru';
        final type = (message.data['type'] as String?) ?? 'message';
        final rawNotificationId = message.data['notification_id'];
        final parsedNotificationId = rawNotificationId is int
            ? rawNotificationId
            : int.tryParse(rawNotificationId?.toString() ?? '') ?? 0;
        final localNotificationId = parsedNotificationId > 0
            ? parsedNotificationId
            : _stableForegroundNotificationId(message, title, body);

        if (parsedNotificationId > 0 &&
            _shownPopupIds.contains(parsedNotificationId)) {
          unawaited(fetchFromServer());
          return;
        }
        if (parsedNotificationId > 0) {
          _shownPopupIds.add(parsedNotificationId);
        }
        unawaited(
          showDeviceNotification(
            id: localNotificationId,
            title: title,
            body: body,
            type: type,
          ),
        );
        unawaited(fetchFromServer());
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        unawaited(fetchFromServer());
      });
    } catch (e) {
      debugPrint('Firebase Messaging setup skipped: $e');
    }
  }

  Future<void> syncTokenToServer() async {
    if (Firebase.apps.isEmpty) {
      debugPrint('Talkie FCM sync: dilewati (Firebase belum diinisialisasi).');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('Talkie FCM sync: dilewati (tidak ada pengguna Firebase login).');
      return;
    }

    final requestUid = user.uid;
    final requestGeneration = _sessionGeneration;

    try {
      if (_fcmToken == null || _fcmToken!.isEmpty) {
        debugPrint('Talkie FCM sync: mengambil token FCM...');
        final token = await FirebaseMessaging.instance.getToken();
        if (token == null || token.isEmpty) {
          debugPrint('Talkie FCM sync: GAGAL mendapatkan token FCM (kosong/null).');
          return;
        }
        if (!_isSessionActive(requestUid, requestGeneration)) {
          debugPrint(
            'Talkie FCM sync: dibatalkan karena sesi berubah setelah token didapat.',
          );
          return;
        }
        _fcmToken = token;
        debugPrint('Talkie FCM sync: token FCM berhasil didapat.');
      } else {
        debugPrint('Talkie FCM sync: memakai token FCM yang sudah tersedia.');
      }

      final token = _fcmToken;
      if (token == null || token.isEmpty) {
        debugPrint('Talkie FCM sync: GAGAL, token FCM tidak tersedia.');
        return;
      }
      if (!_isSessionActive(requestUid, requestGeneration)) {
        debugPrint(
          'Talkie FCM sync: dibatalkan karena sesi berubah sebelum registrasi.',
        );
        return;
      }

      String platform = 'web';
      if (!kIsWeb) {
        platform = defaultTargetPlatform.name;
      }

      debugPrint(
        'Talkie FCM sync: mengirim registrasi token ke server (platform: $platform).',
      );
      final registered = await DatabaseApiService.instance.registerFcmToken(
        fcmToken: token,
        platform: platform,
      );
      if (registered) {
        debugPrint(
          'Talkie FCM sync: registrasi token BERHASIL (platform: $platform).',
        );
      } else {
        debugPrint(
          'Talkie FCM sync: registrasi token GAGAL (platform: $platform).',
        );
      }
    } catch (e) {
      debugPrint(
        'Talkie FCM token sync skipped: ${e.runtimeType} - $e',
      );
    }
  }

  Future<void> detachFcmTokenForLogout() async {
    final hadFirebaseUser =
        Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;
    _fcmToken = null;

    if (hadFirebaseUser) {
      try {
        await DatabaseApiService.instance.unregisterFcmToken();
      } catch (e) {
        debugPrint('Talkie FCM token release skipped: $e');
      }
    }

    if (Firebase.apps.isEmpty) return;
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('Talkie FCM token delete skipped: $e');
    }
  }

  bool _isSessionActive(String uid, int generation) {
    if (generation != _sessionGeneration) return false;
    if (Firebase.apps.isEmpty) return false;
    return FirebaseAuth.instance.currentUser?.uid == uid;
  }

  void startRealtimeSync({Duration interval = const Duration(seconds: 4)}) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(interval, (_) {
      unawaited(fetchFromServer());
    });
  }

  void stopRealtimeSync() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void resetSessionState() {
    _sessionGeneration++;
    _fetchGeneration++;
    _mutationVersion++;
    _fcmToken = null;
    _items.clear();
    _unreadCount = 0;
    _shownPopupIds.clear();
    notifyListeners();
  }

  int _stableForegroundNotificationId(
    RemoteMessage message,
    String title,
    String body,
  ) {
    final rawKey = (message.messageId?.trim().isNotEmpty ?? false)
        ? message.messageId!.trim()
        : '$title|$body|${message.sentTime?.millisecondsSinceEpoch ?? 0}';
    return (rawKey.hashCode.abs() % 1000000000) + 1;
  }

  Future<void> fetchFromServer() async {
    if (Firebase.apps.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final requestUid = user.uid;
    final requestGeneration = _sessionGeneration;
    final fetchGeneration = ++_fetchGeneration;
    final mutationVersion = _mutationVersion;

    final res = await DatabaseApiService.instance.fetchNotifications();
    if (res == null) return;
    if (!_isSessionActive(requestUid, requestGeneration)) return;
    if (fetchGeneration != _fetchGeneration) return;
    if (mutationVersion != _mutationVersion) return;

    final rawList = res['data'] as List<dynamic>? ?? [];
    final parsed = rawList
        .map((e) => TalkieNotification.fromJson(e as Map<String, dynamic>))
        .toList();

    _items
      ..clear()
      ..addAll(parsed);
    _unreadCount = (res['unread_count'] as num?)?.toInt() ??
        parsed.where((n) => !n.isRead).length;
    notifyListeners();
  }

  Future<void> showDeviceNotification({
    int id = 0,
    required String title,
    required String body,
    String type = 'message',
  }) async {
    // OS Local Notification (Android / iOS / macOS)
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      try {
        const androidDetails = AndroidNotificationDetails(
          'talkie_social_channel',
          'Notifikasi Sosial Talkie',
          channelDescription:
              'Pesan masuk, postingan teman, suka, dan pengikut baru',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        );
        const darwinDetails = DarwinNotificationDetails();
        const details = NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
          macOS: darwinDetails,
        );

        await _localNotifications.show(
          id: id == 0 ? DateTime.now().millisecondsSinceEpoch % 100000 : id,
          title: title,
          body: body,
          notificationDetails: details,
        );
      } catch (e) {
        debugPrint('Local OS notification skipped: $e');
      }
    }
  }

  Future<void> markAsRead(int id) async {
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx != -1 && !_items[idx].isRead) {
      _items[idx].isRead = true;
      _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
      _mutationVersion++;
      notifyListeners();
    }
    await DatabaseApiService.instance.markNotificationRead(id);
  }

  Future<void> markAllAsRead() async {
    for (final item in _items) {
      item.isRead = true;
    }
    _unreadCount = 0;
    _mutationVersion++;
    notifyListeners();
    await DatabaseApiService.instance.markAllNotificationsRead();
  }
}
