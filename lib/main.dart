import 'dart:async';
import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/alarm_provider.dart';
import 'screens/home_screen.dart';
import 'screens/alarm_ringing_screen.dart';
import 'utils/app_theme.dart';
import 'services/alarm_scheduler.dart';
import 'services/database_service.dart';
import 'models/alarm_model.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// SharedPreferences key used to track which alarm is currently ringing.
/// Written when alarm fires, cleared when challenges are completed.
/// Lets the app reopen the alarm screen if the user killed the app mid-challenge.
const _kRingingAlarmKey = 'ringing_alarm_id';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  await AlarmScheduler.initialize();

  runApp(const DivyaJagriti());
}

class DivyaJagriti extends StatefulWidget {
  const DivyaJagriti({super.key});

  @override
  State<DivyaJagriti> createState() => _DivyaJagraatiState();
}

class _DivyaJagraatiState extends State<DivyaJagriti> {
  StreamSubscription<AlarmSettings>? _ringSubscription;

  @override
  void initState() {
    super.initState();
    _ringSubscription = Alarm.ringStream.stream.listen(_onAlarmRing);

    // After the first frame the Navigator is ready. Check both:
    // 1. Any alarm that fired while the app was in the foreground but navigation
    //    was missed because the navigator wasn't built yet.
    // 2. Any alarm that was ringing when the user killed the app
    //    (persisted in SharedPreferences) — reopen the challenge screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForPersistedAlarm());
  }

  @override
  void dispose() {
    _ringSubscription?.cancel();
    super.dispose();
  }

  Future<void> _onAlarmRing(AlarmSettings alarmSettings) async {
    final db = DatabaseService();

    // Resolve the base alarm ID via DB lookups rather than a heuristic.
    // Repeating-alarm IDs are stored as (baseId * 10 + dayIndex), so the
    // simple "> 1000" test breaks for small base IDs (e.g. base=50 → day-ID=500).
    AlarmModel? alarm = await db.getAlarmById(alarmSettings.id);
    if (alarm == null && alarmSettings.id >= 10) {
      // Try stripping the day suffix (last digit).
      alarm = await db.getAlarmById(alarmSettings.id ~/ 10);
    }
    final baseId = alarm?.id ?? alarmSettings.id;

    alarm ??= AlarmModel(
      id: baseId,
      label: alarmSettings.notificationSettings.title.replaceFirst('⏰ ', ''),
      hour: alarmSettings.dateTime.hour,
      minute: alarmSettings.dateTime.minute,
      repeatDays: List.filled(7, false),
      isEnabled: true,
      // Default to math challenge so the alarm is never auto-dismissed.
      challenges: [ChallengeType.math],
    );

    // Persist so we can re-navigate if the app is killed before challenges complete.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kRingingAlarmKey, baseId);

    _navigateToRinging(alarm);
  }

  /// Navigate to [AlarmRingingScreen].
  /// Defers if the Navigator isn't ready yet (first-frame race).
  /// Guards against double-push when both [_onAlarmRing] and
  /// [_checkForPersistedAlarm] fire around the same time.
  void _navigateToRinging(AlarmModel alarm) {
    void go() {
      final nav = navigatorKey.currentState;
      if (nav == null) return;

      // Only push if /ringing is not already on the stack.
      bool alreadyShowing = false;
      nav.popUntil((route) {
        if (route.settings.name == '/ringing') alreadyShowing = true;
        return true; // never actually pop
      });
      if (alreadyShowing) return;

      nav.push(
        MaterialPageRoute(
          builder: (_) => AlarmRingingScreen(alarm: alarm),
          settings: const RouteSettings(name: '/ringing'),
        ),
      );
    }

    if (navigatorKey.currentState != null) {
      go();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => go());
    }
  }

  /// Called after the first frame. If SharedPreferences has a ringing alarm ID
  /// (meaning the user killed the app before completing the challenge), push
  /// the alarm screen so the alarm can still be dismissed properly.
  /// [_navigateToRinging] handles dedup if [_onAlarmRing] already navigated.
  Future<void> _checkForPersistedAlarm() async {
    if (navigatorKey.currentState == null) return;

    final prefs = await SharedPreferences.getInstance();
    final ringId = prefs.getInt(_kRingingAlarmKey);
    if (ringId == null) return;

    final db = DatabaseService();
    final alarm = await db.getAlarmById(ringId);
    if (alarm == null) {
      // Alarm was deleted; clean up stale state.
      await prefs.remove(_kRingingAlarmKey);
      return;
    }

    // Re-show the alarm screen so the user must complete the challenge.
    // _navigateToRinging skips the push if /ringing is already on the stack.
    _navigateToRinging(alarm);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AlarmProvider()),
      ],
      child: MaterialApp(
        title: 'Divya Jagriti',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        navigatorKey: navigatorKey,
        home: const HomeScreen(),
      ),
    );
  }
}
