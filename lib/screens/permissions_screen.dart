import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/app_theme.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  Map<String, bool> _statuses = {};

  final _permList = [
    (
      'Notifications',
      Permission.notification,
      'Required to show alarm alerts',
      Icons.notifications_rounded,
    ),
    (
      'Exact Alarms',
      Permission.scheduleExactAlarm,
      'Required for precise alarm timing',
      Icons.alarm_rounded,
    ),
    (
      'Storage / Media Audio',
      Permission.audio,
      'Required to use custom alarm tones',
      Icons.music_note_rounded,
    ),
    (
      'Activity Recognition',
      Permission.activityRecognition,
      'Required for step-count challenge',
      Icons.directions_walk_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkAll();
  }

  Future<void> _checkAll() async {
    final map = <String, bool>{};
    for (final (name, perm, _, __) in _permList) {
      map[name] = await perm.isGranted;
    }
    setState(() => _statuses = map);
  }

  Future<void> _request(String name, Permission perm) async {
    final result = await perm.request();
    setState(() => _statuses[name] = result.isGranted);
    if (!result.isGranted && result.isPermanentlyDenied) {
      await openAppSettings();
    }
  }

  bool get _allGranted => _statuses.values.every((v) => v);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.midnightBlue,
      appBar: AppBar(title: const Text('Permissions')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'For Divya Jagriti to wake you reliably, please grant the following permissions.',
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: AppTheme.ivoryDim),
            ),
            const SizedBox(height: 24),
            ..._permList.map((entry) {
              final (name, perm, desc, icon) = entry;
              final granted = _statuses[name] ?? false;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardBlue,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: granted
                        ? AppTheme.successGreen.withOpacity(0.4)
                        : AppTheme.borderBlue,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon,
                        color:
                            granted ? AppTheme.successGreen : AppTheme.ivoryDim,
                        size: 26),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: TextStyle(
                                color: AppTheme.ivory,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              )),
                          Text(desc,
                              style: const TextStyle(
                                  color: AppTheme.ivoryDim, fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    granted
                        ? const Icon(Icons.check_circle_rounded,
                            color: AppTheme.successGreen, size: 26)
                        : TextButton(
                            onPressed: () => _request(name, perm),
                            style: TextButton.styleFrom(
                              backgroundColor: AppTheme.saffronGlow,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('Grant',
                                style: TextStyle(
                                    color: AppTheme.saffron,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700)),
                          ),
                  ],
                ),
              );
            }),
            const Spacer(),
            if (_allGranted)
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('All Set — Go Back ✓'),
              )
            else
              ElevatedButton(
                onPressed: _checkAll,
                child: const Text('Refresh Status'),
              ),
          ],
        ),
      ),
    );
  }
}
