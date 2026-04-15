import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/alarm_provider.dart';
import '../models/alarm_model.dart';
import '../utils/app_theme.dart';
import 'alarm_editor_screen.dart';
import 'alarm_ringing_screen.dart';
import 'permissions_screen.dart';
import '../widgets/alarm_card.dart';
import '../widgets/starfield_background.dart';
import 'package:google_fonts/google_fonts.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AlarmProvider>().loadAlarms();
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _dayGreeting() {
    final h = DateTime.now().hour;
    if (h >= 4 && h < 6) return 'Brahma Muhurta 🌄';
    if (h >= 6 && h < 12) return 'Suprabhatam 🌅';
    if (h >= 12 && h < 17) return 'Good Afternoon ☀️';
    if (h >= 17 && h < 21) return 'Sandhya Kaal 🌇';
    return 'Shubha Ratri 🌙';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.midnightBlue,
      body: Stack(
        children: [
          const StarfieldBackground(),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(child: _buildAlarmList()),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFAB(context),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _dayGreeting(),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.saffron,
                            letterSpacing: 0.5,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Divya Jagriti',
                      style: GoogleFonts.cormorantGaramond(
                        color: AppTheme.ivory,
                        fontSize: 30,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PermissionsScreen()),
                    ),
                    icon: const Icon(Icons.shield_rounded,
                        color: AppTheme.ivoryDim, size: 22),
                    tooltip: 'Permissions',
                  ),
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (_, child) =>
                        Transform.scale(scale: _pulseAnim.value, child: child),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppTheme.saffron.withOpacity(0.6),
                            width: 1.5),
                        color: AppTheme.saffronGlow,
                      ),
                      child: Center(
                        child: Text(
                          'ॐ',
                          style:
                              GoogleFonts.tiroDevanagariHindi(color: AppTheme.saffron, fontSize: 22),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Consumer<AlarmProvider>(
            builder: (_, provider, __) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.cardBlue,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppTheme.saffron.withOpacity(0.25), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule_rounded,
                      color: AppTheme.saffron, size: 18),
                  const SizedBox(width: 10),
                  Text(
                    provider.loading ? 'Loading...' : provider.nextAlarmLabel,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppTheme.ivory,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildAlarmList() {
    return Consumer<AlarmProvider>(
      builder: (context, provider, _) {
        if (provider.loading) {
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.saffron));
        }
        if (provider.alarms.isEmpty) return _buildEmptyState(context);
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          itemCount: provider.alarms.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final alarm = provider.alarms[index];
            return AlarmCard(
              alarm: alarm,
              onTap: () => _editAlarm(context, alarm),
              onToggle: () => provider.toggleAlarm(alarm),
              onDelete: () => _deleteAlarm(context, alarm),
              onLongPress: () => _testAlarm(context, alarm),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🌙', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 20),
            Text(
              'Silence before the dawn',
              style: GoogleFonts.cormorantGaramond(
                color: AppTheme.ivory,
                fontSize: 24,
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Set your first alarm and\nclaim the morning.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.ivoryDim, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAB(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ElevatedButton.icon(
        onPressed: () => _addAlarm(context),
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text('New Alarm'),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(200, 54),
          elevation: 8,
          shadowColor: AppTheme.saffron.withOpacity(0.4),
        ),
      ),
    );
  }

  void _addAlarm(BuildContext context) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const AlarmEditorScreen()));

  void _editAlarm(BuildContext context, AlarmModel alarm) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AlarmEditorScreen(alarm: alarm)));

  void _testAlarm(BuildContext context, AlarmModel alarm) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AlarmRingingScreen(alarm: alarm)));

  void _deleteAlarm(BuildContext context, AlarmModel alarm) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardBlue,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Alarm',
            style: TextStyle(color: AppTheme.ivory)),
        content: Text('Delete "${alarm.label}"?',
            style: const TextStyle(color: AppTheme.ivoryDim)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.ivoryDim)),
          ),
          TextButton(
            onPressed: () {
              context.read<AlarmProvider>().deleteAlarm(alarm.id);
              Navigator.pop(context);
            },
            child: const Text('Delete',
                style: TextStyle(
                    color: AppTheme.errorRed, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
