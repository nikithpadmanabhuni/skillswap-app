import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Phone notifications (free): FCM permission + token saved owner-only,
/// foreground FCM shown as a local notification, and new in-app alerts
/// (request / accept / chat) shown while the app is running.
/// Closed-app FCM sending needs the relay server key (Firebase console).
@pragma('vm:entry-point')
Future<void> _bgHandler(RemoteMessage message) async {}

class PushService {
  static final _local = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (kIsWeb || _ready) return;
    _ready = true;
    FirebaseMessaging.onBackgroundMessage(_bgHandler);
    await _local.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ));
    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n != null) show(n.title ?? 'SkillSwap', n.body ?? '');
    });
  }

  static Future<bool> enable() async {
    await init();
    final settings = await FirebaseMessaging.instance.requestPermission();
    final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    if (!granted) return false;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final token = await FirebaseMessaging.instance.getToken();
    if (uid != null && token != null) {
      await FirebaseFirestore.instance
          .doc('users/$uid/private/fcm')
          .set({'token': token, 'platform': 'android', 'updatedAt': DateTime.now().toIso8601String()});
    }
    return true;
  }

  static Future<void> show(String title, String body) async {
    if (kIsWeb) return;
    await init();
    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'skillswap_alerts',
          'SkillSwap alerts',
          channelDescription: 'Swap requests, accepts and chat messages',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
