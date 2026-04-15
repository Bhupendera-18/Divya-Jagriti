import 'package:flutter/foundation.dart';
import '../models/alarm_model.dart';
import '../services/database_service.dart';
import '../services/alarm_scheduler.dart';

class AlarmProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  List<AlarmModel> _alarms = [];
  bool _loading = true;

  List<AlarmModel> get alarms => List.unmodifiable(_alarms);
  bool get loading => _loading;

  Future<void> loadAlarms() async {
    _loading = true;
    notifyListeners();
    _alarms = await _db.getAllAlarms();
    _alarms.sort((a, b) {
      final aMin = a.hour * 60 + a.minute;
      final bMin = b.hour * 60 + b.minute;
      return aMin.compareTo(bMin);
    });
    _loading = false;
    notifyListeners();
  }

  Future<void> addAlarm(AlarmModel alarm) async {
    await _db.insertAlarm(alarm);
    _alarms.add(alarm);
    _sortAlarms();
    notifyListeners();
    if (alarm.isEnabled) {
      await AlarmScheduler.scheduleAlarm(alarm);
    }
  }

  Future<void> updateAlarm(AlarmModel alarm) async {
    await _db.updateAlarm(alarm);
    final idx = _alarms.indexWhere((a) => a.id == alarm.id);
    if (idx >= 0) _alarms[idx] = alarm;
    _sortAlarms();
    await AlarmScheduler.cancelAlarm(alarm.id);
    if (alarm.isEnabled) {
      await AlarmScheduler.scheduleAlarm(alarm);
    }
    notifyListeners();
  }

  Future<void> toggleAlarm(AlarmModel alarm) async {
    final updated = alarm.copyWith(isEnabled: !alarm.isEnabled);
    await updateAlarm(updated);
  }

  Future<void> deleteAlarm(int id) async {
    await _db.deleteAlarm(id);
    await AlarmScheduler.cancelAlarm(id);
    _alarms.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  int generateId() {
    // Use time-based unique int
    return DateTime.now().millisecondsSinceEpoch % 100000;
  }

  void _sortAlarms() {
    _alarms.sort((a, b) {
      final aMin = a.hour * 60 + a.minute;
      final bMin = b.hour * 60 + b.minute;
      return aMin.compareTo(bMin);
    });
  }

  String get nextAlarmLabel {
    final enabled = _alarms.where((a) => a.isEnabled).toList();
    if (enabled.isEmpty) return 'No alarms set';
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    for (final alarm in enabled) {
      final alarmMin = alarm.hour * 60 + alarm.minute;
      if (alarmMin > nowMin) {
        final diff = alarmMin - nowMin;
        final h = diff ~/ 60;
        final m = diff % 60;
        return h > 0 ? 'Next in ${h}h ${m}m' : 'Next in ${m}m';
      }
    }
    // Next is tomorrow
    final first = enabled.first;
    final alarmMin = first.hour * 60 + first.minute;
    final diff = (24 * 60 - nowMin) + alarmMin;
    final h = diff ~/ 60;
    final m = diff % 60;
    return 'Next in ${h}h ${m}m';
  }
}
