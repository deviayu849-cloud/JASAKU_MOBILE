
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import '../screens/notification_page.dart';
import 'api_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
    ) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('FCM BACKGROUND DITERIMA');
  print('Message ID: ${message.messageId}');
  print('Title: ${message.notification?.title}');
  print('Body: ${message.notification?.body}');
}

class NotificationService {
  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel =
  AndroidNotificationChannel(
    'jasaku_notifications',
    'Notifikasi JASAKU',
    description: 'Notifikasi pesanan dan aktivitas JASAKU',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static final StreamController<RemoteMessage> _receivedController =
      StreamController<RemoteMessage>.broadcast();

  /// Stream broadcast saat push notification diterima ketika aplikasi aktif (foreground).
  static Stream<RemoteMessage> get onNotificationReceived =>
      _receivedController.stream;

  static bool _initialized = false;

  /// Menampilkan notifikasi lokal di status bar HP
  static Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            enableVibration: true,
            playSound: true,
          ),
        ),
        payload: payload,
      );
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi lokal: $e');
    }
  }

  /// Buka halaman notifikasi langsung di dalam aplikasi
  static Future<void> navigateToNotificationPage() async {
    try {
      final token = await ApiService.getToken();
      if (token == null || token.isEmpty) return;

      final prefs = await SharedPreferences.getInstance();
      final role = prefs.getString('role') ?? 'customer';
      final isTechnician = role == 'technician';

      // Tunggu hingga context / navigatorKey siap
      int attempts = 0;
      while (navigatorKey.currentState == null && attempts < 25) {
        await Future.delayed(const Duration(milliseconds: 150));
        attempts++;
      }

      if (navigatorKey.currentState != null) {
        navigatorKey.currentState!.push(
          MaterialPageRoute(
            builder: (_) => NotificationPage(isTechnician: isTechnician),
          ),
        );
      }
    } catch (e) {
      debugPrint('Gagal navigasi ke halaman notifikasi: $e');
    }
  }

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        navigateToNotificationPage();
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_channel);
    await androidPlugin?.requestNotificationsPermission();

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      'Status izin notifikasi: ${settings.authorizationStatus}',
    );

    // Menampilkan notifikasi pop-up (heads-up) ketika aplikasi sedang terbuka (foreground)
    // sekaligus memberi tahu dashboard untuk refresh badge lonceng secara real-time.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final title = message.notification?.title ??
          message.data['title']?.toString() ??
          'JASAKU';
      final body = message.notification?.body ??
          message.data['body']?.toString() ??
          message.data['message']?.toString() ??
          '';

      if (title.isNotEmpty || body.isNotEmpty) {
        await _localNotifications.show(
          id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              importance: Importance.max,
              priority: Priority.max,
              icon: '@mipmap/ic_launcher',
              playSound: true,
              enableVibration: true,
            ),
          ),
        );
      }

      if (!_receivedController.isClosed) {
        _receivedController.add(message);
      }
    });

    // Ketika pengguna membuka notifikasi dari luar/latar belakang (background).
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        print('Notifikasi dibuka dari background: ${message.messageId}');
        navigateToNotificationPage();
      },
    );

    // Ketika aplikasi dibuka melalui notifikasi saat tertutup total (terminated).
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      print('Aplikasi dibuka melalui notifikasi: ${initialMessage.messageId}');
      Future.delayed(const Duration(milliseconds: 800), () {
        navigateToNotificationPage();
      });
    }

    final launchDetails = await _localNotifications.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      Future.delayed(const Duration(milliseconds: 800), () {
        navigateToNotificationPage();
      });
    }

    // Mengambil dan menyinkronkan token FCM.
    await syncFcmToken();

    // Memperbarui token jika Firebase memberikan token baru.
    _messaging.onTokenRefresh.listen((newToken) async {
      await _saveTokenSafely(newToken);
    });
  }

  static Future<void> syncFcmToken() async {
    final token = await _messaging.getToken();

    if (token != null && token.isNotEmpty) {
      await _saveTokenSafely(token);
    }
  }

  static Future<void> _saveTokenSafely(String token) async {
    try {
      await ApiService.saveFcmToken(token);
      print('FCM Token berhasil disinkronkan ke Laravel.');
    } catch (e) {
      // Dapat terjadi jika pengguna belum login atau server belum aktif.
      print('FCM Token belum berhasil disinkronkan: $e');
    }
  }
}
