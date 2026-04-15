import 'dart:developer';
import 'package:alarm/alarm.dart';
import '../models/alarm_model.dart';

class AlarmScheduler {
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    await Alarm.init(showDebugLogs: true);
    _initialized = true;
    log('AlarmScheduler initialized');
  }

  static Future<void> scheduleAlarm(AlarmModel alarm) async {
    if (!alarm.isEnabled) return;
    await initialize();

    final now = DateTime.now();
    final scheduledDays = <int>[];

    for (int i = 0; i < 7; i++) {
      if (alarm.repeatDays[i]) scheduledDays.add(i);
    }

    if (scheduledDays.isEmpty) {
      // One-time alarm
      var scheduled = DateTime(now.year, now.month, now.day, alarm.hour, alarm.minute);
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      await _setAlarm(alarm, scheduled, alarm.id);
    } else {
      // Repeating — schedule next occurrence for each active day
      for (final day in scheduledDays) {
        // Our model: Sun=0, Mon=1 ... Sat=6
        // DateTime.weekday: Mon=1 ... Sun=7 → convert to Sun=0 base: weekday % 7
        final todayIndex = now.weekday % 7;
        int daysUntil = (day - todayIndex + 7) % 7;
        if (daysUntil == 0) {
          final todayAlarm = DateTime(now.year, now.month, now.day, alarm.hour, alarm.minute);
          if (!todayAlarm.isAfter(now)) daysUntil = 7;
        }
        final scheduled = DateTime(now.year, now.month, now.day + daysUntil, alarm.hour, alarm.minute);
        final notifId = (alarm.id * 10 + day).clamp(1, 2147483647);
        await _setAlarm(alarm, scheduled, notifId);
      }
    }

    log('Alarm ${alarm.id} "${alarm.label}" scheduled');
  }

  static Future<void> _setAlarm(AlarmModel alarm, DateTime dateTime, int id) async {
    final audioPath = alarm.audioPath ?? 'assets/sounds/default_alarm.mp3';

    final settings = AlarmSettings(
      id: id,
      dateTime: dateTime,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: true,
      volume: 1.0,
      volumeEnforced: true,
      fadeDuration: 3.0,
      androidFullScreenIntent: true,
      warningNotificationOnKill: false,
      notificationSettings: NotificationSettings(
        title: '⏰ ${alarm.label}',
        body: 'Tap to dismiss with your challenge',
        stopButton: 'Dismiss',
      ),
    );

    final success = await Alarm.set(alarmSettings: settings);
    log('Alarm $id set: $success at $dateTime');
  }

  static Future<void> cancelAlarm(int alarmId) async {
    await initialize();
    // Cancel base id
    await Alarm.stop(alarmId);
    // Cancel all possible day-based IDs
    for (int day = 0; day < 7; day++) {
      final id = (alarmId * 10 + day).clamp(1, 2147483647);
      await Alarm.stop(id);
    }
    log('Alarm $alarmId cancelled');
  }

  static Future<void> cancelAll() async {
    await initialize();
    await Alarm.stopAll();
  }

  static Future<void> stopRinging(int alarmId) async {
    await initialize();
    await Alarm.stop(alarmId);
  }
}
