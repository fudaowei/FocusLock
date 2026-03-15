import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
  }

  void _onNotificationTap(NotificationResponse response) {
    // Navigate to active session screen if tapped
    debugPrint('Notification tapped: ${response.payload}');
  }

  Future<void> showDailyReviewReminder() async {
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      'daily_review_channel',
      '每日回顾',
      channelDescription: '提醒您进行每日学习回顾',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      2001,
      '今日回顾时间到了',
      '记得写下今天的学习感悟和总结哦！',
      details,
      payload: 'daily_review',
    );
  }

  Future<void> showSessionCompleteNotification(int minutes) async {
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      'session_complete_channel',
      '专注完成',
      channelDescription: '专注会话完成通知',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      2002,
      '专注完成！',
      '太棒了！你坚持专注了 $minutes 分钟！',
      details,
      payload: 'session_complete',
    );
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
