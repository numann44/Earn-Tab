import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class ShiftTimerNotificationService {
  static final ShiftTimerNotificationService _instance =
      ShiftTimerNotificationService._internal();
  factory ShiftTimerNotificationService() => _instance;
  ShiftTimerNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _platform = MethodChannel(
    'com.example.earn_tab/notifications',
  );
  bool _isInitialized = false;

  static const int _notificationId = 888;
  static const String _channelId = 'active_shift_timer';
  static const String _channelName = 'Active Shift Timer';
  static const String _channelDesc = 'Shows a live timer of your active shift';

  Future<void> initialize() async {
    if (_isInitialized) return;

    if (!kIsWeb) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance
            .low, // low importance so it does not alert/sound constantly
        playSound: false,
        enableVibration: false,
        showBadge: false,
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(channel);
    }
    _isInitialized = true;
  }

  Future<void> showActiveShiftNotification(
    DateTime startTime, {
    double hourlyRate = 0.0,
  }) async {
    if (!_isInitialized) await initialize();

    final prefs = await SharedPreferences.getInstance();
    final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';

    if (!kIsWeb) {
      if (Platform.isAndroid || Platform.isIOS) {
        try {
          final currencySymbol = isTr ? 'TL' : '\$';
          await _platform.invokeMethod('startShiftService', {
            'startTimeMillis': startTime.millisecondsSinceEpoch,
            'hourlyRate': hourlyRate,
            'isTr': isTr,
            'currencySymbol': currencySymbol,
          });
        } catch (e) {
          debugPrint('Error starting native shift service: $e');
        }
        if (Platform.isAndroid) {
          return; // Android Foreground Service handles notifications directly
        }
      }
    }

    // iOS/Fallback layout for static Notification Center entry
    final startTimeStr = DateFormat('HH:mm').format(startTime);
    final elapsed = DateTime.now().difference(startTime);
    final hours = elapsed.inHours;
    final minutes = elapsed.inMinutes % 60;

    final title = isTr ? 'Aktif Vardiya' : 'Shift Active';
    final body = isTr
        ? 'Başlangıç: $startTimeStr | Süre: ${hours}sa ${minutes}dk'
        : 'Started: $startTimeStr | Duration: ${hours}h ${minutes}m';

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true, // Pinned, cannot be dismissed by swiping
      showWhen: true,
      usesChronometer: true,
      when: startTime.millisecondsSinceEpoch,
      icon: '@mipmap/ic_launcher',
      onlyAlertOnce: true,
      playSound: false,
      enableVibration: false,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: false,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      _notificationId,
      title,
      body,
      details,
      payload: 'active_shift',
    );
  }

  Future<void> cancelActiveShiftNotification() async {
    if (!_isInitialized) await initialize();

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await _platform.invokeMethod('stopShiftService');
      } catch (e) {
        debugPrint('Error stopping native shift service: $e');
      }
      if (Platform.isAndroid) return;
    }

    await _localNotifications.cancel(_notificationId);
  }
}
