import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// خدمة التنبيهات الفورية لمكتبة الطلبة:
/// تُنبه المدير فوراً عند وصول (طلب مادة) أو (بلاغ طالب) فقط — بدون طلبات كلمة المرور.
class AdminNotifyService {
  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _matSub;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _repSub;
  static bool _initialized = false;
  static bool _matPrimed = false;
  static bool _repPrimed = false;

  static Future<void> initAndListen(FirebaseFirestore db) async {
    if (_initialized) return;
    _initialized = true;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _local.initialize(const InitializationSettings(android: androidInit));

      // طلب إذن الإشعارات على أندرويد 13+
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      // ربط قناة FCM اختيارياً لتنبيهات الخلفية عبر Cloudflare Worker
      try {
        final msg = FirebaseMessaging.instance;
        await msg.requestPermission();
        await msg.subscribeToTopic('admin_alerts');
      } catch (_) {}
    } catch (_) {}

    // مستمع لحظي لطلبات المواد الجديدة فقط
    _matSub?.cancel();
    _matSub = db.collection('material_requests').snapshots().listen((snap) {
      if (!_matPrimed) {
        _matPrimed = true;
        return;
      }
      for (final ch in snap.docChanges) {
        if (ch.type == DocumentChangeType.added) {
          final d = ch.doc.data() ?? {};
          final subject = (d['subject'] ?? d['title'] ?? d['material'] ?? 'مادة جديدة').toString();
          final faculty = (d['faculty'] ?? '').toString();
          showAlert(
            title: 'طلب مادة جديد 📚',
            body: faculty.isNotEmpty ? '$subject — $faculty' : subject,
          );
        }
      }
    }, onError: (_) {});

    // مستمع لحظي لبلاغات الطلبة الجديدة فقط
    _repSub?.cancel();
    _repSub = db.collection('student_reports').snapshots().listen((snap) {
      if (!_repPrimed) {
        _repPrimed = true;
        return;
      }
      for (final ch in snap.docChanges) {
        if (ch.type == DocumentChangeType.added) {
          final d = ch.doc.data() ?? {};
          final note = (d['reason'] ?? d['message'] ?? d['body'] ?? 'بلاغ جديد من طالب').toString();
          showAlert(
            title: 'بلاغ جديد من طالب ⚠️',
            body: note,
          );
        }
      }
    }, onError: (_) {});
  }

  static Future<void> showAlert({required String title, required String body}) async {
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'maktaba_admin_alerts',
          'تنبيهات مكتبة الطلبة',
          channelDescription: 'إشعارات طلبات المواد والبلاغات الجديدة فقط',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        ),
      );
      await _local.show(DateTime.now().millisecondsSinceEpoch ~/ 1000, title, body, details);
    } catch (_) {}
  }

  static void dispose() {
    _matSub?.cancel();
    _repSub?.cancel();
    _matSub = null;
    _repSub = null;
    _initialized = false;
    _matPrimed = false;
    _repPrimed = false;
  }
}
