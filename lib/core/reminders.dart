import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:timezone/timezone.dart' as tz;

/// Kunlik eslatma telefonning oʻzida ishlaydi, serverga hech narsa yuborilmaydi.
///
/// Oldindan faqat uch kunlik xabar qoʻyiladi va har ochilishda yangilanadi:
/// uchta eslatma javobsiz qolsa, ular oʻzi toʻxtaydi.
class Reminders {
  static const days = 3;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_reminder'),
      ),
    );
    _ready = true;
  }

  /// Eslatma vaqtlari: bugun mashq qilingan boʻlsa yoki vaqt oʻtgan boʻlsa, ertadan boshlanadi.
  static List<DateTime> times(
    DateTime now,
    int minutes, {
    bool doneToday = false,
  }) {
    var first = DateTime(
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (doneToday || !first.isAfter(now)) {
      first = DateTime(
        first.year,
        first.month,
        first.day + 1,
        first.hour,
        first.minute,
      );
    }
    return [
      for (var i = 0; i < days; i++)
        DateTime(
          first.year,
          first.month,
          first.day + i,
          first.hour,
          first.minute,
        ),
    ];
  }

  /// Ruxsat soʻraydi. `false` — oʻquvchi rad etgan.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  static Future<void> refresh() async {
    if (!supported) return;
    final s = AppState.instance;
    final minutes = s.reminderAt;
    try {
      await _init();
      await _plugin.cancelAll();
      if (minutes == null) return;
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'daily',
          translate(s.lang, 'reminders'),
          color: const Color(0xFF10264D),
        ),
      );
      final list = times(
        DateTime.now(),
        minutes,
        doneToday: s.answeredToday >= kDailyGoal,
      );
      for (var i = 0; i < list.length; i++) {
        await _plugin.zonedSchedule(
          id: i,
          title: translate(s.lang, 'app_name'),
          body: translate(s.lang, 'reminder_text'),
          scheduledDate: tz.TZDateTime.from(list[i], tz.UTC),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Reminders error: $e');
    }
  }
}
