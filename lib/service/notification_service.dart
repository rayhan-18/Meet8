import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../api/api_service.dart';
import '../firebase_options.dart';
import '../screens/chat_room_screen.dart';
import '../screens/notification_detail_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM] Pesan BACKGROUND: ${message.messageId}');
  debugPrint('[FCM] Data: ${message.data}');
}

class NotificationService {
  NotificationService._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  static final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();

  static Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundController.stream;

  static String? _lastOpenedKey;
  static DateTime? _lastOpenedAt;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'Notifikasi Penting',
    description: 'Channel untuk notifikasi dari Firebase Cloud Messaging',
    importance: Importance.max,
  );

  static Future<void> registerCurrentToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('[API] Token FCM tidak tersedia, device belum didaftarkan.');
        return;
      }
      if (FirebaseAuth.instance.currentUser == null) {
        debugPrint('[API] Belum login, device belum didaftarkan.');
        return;
      }
      await ApiService().registerDevice(token);
      debugPrint('[API] Device terdaftar di backend.');
    } catch (e) {
      debugPrint('[API] Gagal mendaftarkan device: $e');
    }
  }

  static Future<void> _markReadBestEffort(Map<String, dynamic> data) async {
    try {
      final rawId = data['notification_id'];
      if (rawId == null) return;
      final id = int.tryParse(rawId.toString());
      if (id == null) return;
      if (FirebaseAuth.instance.currentUser == null) return;
      await ApiService().markRead(id);
      debugPrint('[API] Notifikasi $id ditandai dibaca.');
    } catch (e) {
      debugPrint('[API] Gagal menandai notifikasi dibaca: $e');
    }
  }

  static Future<void> init() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] Status izin: ${settings.authorizationStatus}');

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _localNotif.initialize(
      settings: const InitializationSettings(android: androidInit),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final data = _decodePayload(response.payload);
        if (data != null) unawaited(_openDetail(data));
      },
    );
    await _localNotif
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    try {
      final token = await _messaging.getToken();
      debugPrint('[FCM] TOKEN: $token');
      await simpanTokenFirestore(token);
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
    }
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] TOKEN BARU: $newToken');
      await simpanTokenFirestore(newToken);
      try {
        if (FirebaseAuth.instance.currentUser == null) return;
        await ApiService().registerDevice(newToken);
        debugPrint('[API] Device diperbarui di backend.');
      } catch (e) {
        debugPrint('[API] Gagal memperbarui device: $e');
      }
    });

    await subscribeKelas();

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM] Dibuka dari BACKGROUND');
      unawaited(_openDetail(_messageToMap(message)));
    });

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('[FCM] Dibuka dari kondisi MATI (terminated)');
      unawaited(_openDetail(_messageToMap(initialMessage)));
    }

    final launchDetails = await _localNotif.getNotificationAppLaunchDetails();
    final payload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final data = _decodePayload(payload);
      if (data != null) unawaited(_openDetail(data));
    }

    await registerCurrentToken();
  }

  static Future<void> subscribeKelas() async {
    await _messaging.subscribeToTopic('kelas');
    debugPrint('[FCM] Subscribe topic kelas');
  }

  static Future<void> unsubscribeKelas() async {
    await _messaging.unsubscribeFromTopic('kelas');
    debugPrint('[FCM] Unsubscribe topic kelas');
  }

  static Future<void> simpanTokenFirestore([String? tokenBaru]) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final token = tokenBaru ?? await _messaging.getToken();
    if (token == null) return;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email,
      'fcm_token': token,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    debugPrint('[FCM] Pesan FOREGROUND: ${message.notification?.title}');
    _foregroundController.add(message);

    final type = message.data['type']?.toString();
    if (type == 'chat_read' || type == 'chat_delivered') return;

    final notification = message.notification;
    if (notification == null) return;

    final chatId = _chatId(message.data);
    if (type == 'chat' &&
        chatId != null &&
        ChatRoomScreen.activeChatId == chatId) {
      return;
    }

    await _localNotif.show(
      id: type == 'chat' && chatId != null
          ? 100000 + chatId
          : notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          tag: type == 'chat' && chatId != null ? 'chat_$chatId' : null,
        ),
      ),
      payload: jsonEncode(_messageToMap(message)),
    );
  }

  static Map<String, dynamic> _messageToMap(RemoteMessage message) {
    return {
      'title': message.notification?.title ?? '-',
      'body': message.notification?.body ?? '-',
      ...message.data,
    };
  }

  static Map<String, dynamic>? _decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (e) {
      debugPrint('[FCM] Payload notifikasi tidak valid: $e');
    }
    return null;
  }

  static int? _chatId(Map<String, dynamic> data) {
    return int.tryParse(data['chat_id']?.toString() ?? '');
  }

  static bool _isDuplicateOpen(Map<String, dynamic> data) {
    final key = [
      data['type'],
      data['chat_id'],
      data['message_id'],
      data['notification_id'],
      data['title'],
      data['body'],
    ].join('|');
    final now = DateTime.now();
    final lastAt = _lastOpenedAt;
    if (_lastOpenedKey == key &&
        lastAt != null &&
        now.difference(lastAt) < const Duration(seconds: 3)) {
      return true;
    }
    _lastOpenedKey = key;
    _lastOpenedAt = now;
    return false;
  }

  static Future<void> _openDetail(Map<String, dynamic> data) async {
    if (_isDuplicateOpen(data)) return;

    final type = data['type']?.toString();
    if (type == 'chat_read' || type == 'chat_delivered') return;

    final chatId = _chatId(data);
    if (type == 'chat' && chatId != null) {
      if (ChatRoomScreen.openChatId == chatId) return;
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance
            .authStateChanges()
            .firstWhere((user) => user != null);
      }
      if (ChatRoomScreen.openChatId == chatId) return;
      final title =
          data['chat_title']?.toString() ??
          data['sender_name']?.toString() ??
          data['title']?.toString() ??
          'Chat';
      final avatarSeed =
          int.tryParse(data['sender_id']?.toString() ?? '') ?? chatId;
      final page = ChatRoomScreen(
        chatId: chatId,
        title: title.isEmpty ? 'Chat' : title,
        avatarSeed: avatarSeed,
      );
      await _pushPage(
        page,
        replaceCurrentRoom: ChatRoomScreen.openChatId != null,
      );
      return;
    }

    _markReadBestEffort(data);
    await _pushPage(NotificationDetailScreen(data: data));
  }

  static Future<void> _pushPage(
    Widget page, {
    bool replaceCurrentRoom = false,
  }) async {
    var navigator = navigatorKey.currentState;
    var attempts = 0;
    while (navigator == null && attempts < 50) {
      await WidgetsBinding.instance.endOfFrame;
      navigator = navigatorKey.currentState;
      attempts++;
    }
    if (navigator == null) {
      debugPrint('[FCM] Navigator belum siap, halaman tidak dibuka.');
      return;
    }
    final route = MaterialPageRoute(builder: (_) => page);
    if (replaceCurrentRoom) {
      await navigator.pushReplacement(route);
    } else {
      await navigator.push(route);
    }
  }
}
