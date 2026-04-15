import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/alarm_model.dart';
import '../services/quote_service.dart';
import '../providers/alarm_provider.dart';
import '../utils/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';

class AlarmEditorScreen extends StatefulWidget {
  final AlarmModel? alarm;
  const AlarmEditorScreen({super.key, this.alarm});

  @override
  State<AlarmEditorScreen> createState() => _AlarmEditorScreenState();
}

class _AlarmEditorScreenState extends State<AlarmEditorScreen> {
  late int _hour;
  late int _minute;
  late List<bool> _repeatDays;
  late List<ChallengeType> _challenges;
  late MathDifficulty _mathDifficulty;
  late TextEditingController _labelCtrl;
  late TextEditingController _writingCtrl;
  late TextEditingController _hourCtrl;
  late TextEditingController _minuteCtrl;
  late int _physicalSteps;
  String? _audioPath;
  List<String>? _memorySequence;

  bool get _isEditing => widget.alarm != null;

  @override
  void initState() {
    super.initState();
    final a = widget.alarm;
    final now = DateTime.now();
    _hour = a?.hour ?? (now.hour + 1) % 24;
    _minute = a?.minute ?? 0;
    _repeatDays = a?.repeatDays ?? List.filled(7, false);
    _challenges = a?.challenges ?? [ChallengeType.math];
    _mathDifficulty = a?.mathDifficulty ?? MathDifficulty.medium;
    _labelCtrl = TextEditingController(text: a?.label ?? 'Wake Up');
    _writingCtrl = TextEditingController(
      text: a?.writingPrompt ??
          'I rise with gratitude. Today I will be disciplined, focused, and kind.',
    );
    _hourCtrl = TextEditingController(text: _hour.toString().padLeft(2, '0'));
    _minuteCtrl = TextEditingController(text: _minute.toString().padLeft(2, '0'));
    _physicalSteps = a?.physicalSteps ?? 20;
    _audioPath = a?.audioPath;
    _memorySequence = a?.memorySequence;
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _writingCtrl.dispose();
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.midnightBlue,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Alarm' : 'New Alarm'),
        actions: [
          TextButton(
            onPressed: _saveAlarm,
            child: Text(
              'Save',
              style: TextStyle(
                color: AppTheme.saffron,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildTimePicker(),
          const SizedBox(height: 24),
          _buildLabelField(),
          const SizedBox(height: 24),
          _buildDaySelector(),
          const SizedBox(height: 24),
          _buildToneSelector(),
          const SizedBox(height: 24),
          _buildChallengesSection(),
          const SizedBox(height: 24),
          if (_challenges.contains(ChallengeType.math))
            _buildMathSettings(),
          if (_challenges.contains(ChallengeType.writing))
            _buildWritingSettings(),
          if (_challenges.contains(ChallengeType.physical))
            _buildPhysicalSettings(),
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: _saveAlarm,
            child: Text(_isEditing ? 'Update Alarm' : 'Set Alarm ✓'),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildTimePicker() {
    return _SectionCard(
      child: Column(
        children: [
          // Big time display
          Text(
            '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
            style: GoogleFonts.cormorantGaramond(
              color: AppTheme.saffron,
              fontSize: 72,
              fontWeight: FontWeight.w300,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 20),
          // HH : MM keyboard inputs
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TimeField(
                label: 'HH',
                controller: _hourCtrl,
                max: 23,
                onChanged: (v) => setState(() => _hour = v),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  ':',
                  style: GoogleFonts.cormorantGaramond(
                    color: AppTheme.saffron,
                    fontSize: 40,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
              _TimeField(
                label: 'MM',
                controller: _minuteCtrl,
                max: 59,
                onChanged: (v) => setState(() => _minute = v),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Quick presets
          Wrap(
            spacing: 8,
            children: [
              _timePreset('5:00', 5, 0),
              _timePreset('5:30', 5, 30),
              _timePreset('6:00', 6, 0),
              _timePreset('6:30', 6, 30),
              _timePreset('7:00', 7, 0),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timePreset(String label, int h, int m) {
    final selected = _hour == h && _minute == m;
    return GestureDetector(
      onTap: () => setState(() {
        _hour = h;
        _minute = m;
        _hourCtrl.text = h.toString().padLeft(2, '0');
        _minuteCtrl.text = m.toString().padLeft(2, '0');
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: selected ? AppTheme.saffronGlow : AppTheme.deepBlue,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.saffron : AppTheme.borderBlue,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.saffron : AppTheme.ivoryDim,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildLabelField() {
    return _SectionCard(
      title: 'Label',
      child: TextField(
        controller: _labelCtrl,
        style: const TextStyle(color: AppTheme.ivory),
        decoration: const InputDecoration(
          hintText: 'e.g. Morning Sadhana',
        ),
      ),
    );
  }

  Widget _buildDaySelector() {
    const days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const fullDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return _SectionCard(
      title: 'Repeat',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final sel = _repeatDays[i];
              return GestureDetector(
                onTap: () => setState(() => _repeatDays[i] = !_repeatDays[i]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sel ? AppTheme.saffron : AppTheme.deepBlue,
                    border: Border.all(
                      color: sel ? AppTheme.saffron : AppTheme.borderBlue,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      days[i],
                      style: TextStyle(
                        color: sel ? AppTheme.midnightBlue : AppTheme.ivoryDim,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _repeatPreset('Weekdays', [false, true, true, true, true, true, false]),
              const SizedBox(width: 8),
              _repeatPreset('Weekend', [true, false, false, false, false, false, true]),
              const SizedBox(width: 8),
              _repeatPreset('Daily', List.filled(7, true)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _repeatPreset(String label, List<bool> days) {
    return GestureDetector(
      onTap: () => setState(() => _repeatDays = List.from(days)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.deepBlue,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderBlue),
        ),
        child: Text(
          label,
          style: const TextStyle(color: AppTheme.ivoryDim, fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildToneSelector() {
    return _SectionCard(
      title: 'Alarm Tone',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _audioPath != null
                      ? _audioPath!.split('/').last
                      : 'Default Tone',
                  style: TextStyle(
                    color: _audioPath != null
                        ? AppTheme.ivory
                        : AppTheme.ivoryDim,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _pickAudio,
                icon: const Icon(Icons.folder_open_rounded, size: 18),
                label: const Text('Browse'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
            ],
          ),
          if (_audioPath != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => setState(() => _audioPath = null),
              icon: const Icon(Icons.close_rounded,
                  size: 16, color: AppTheme.errorRed),
              label: const Text('Use Default',
                  style: TextStyle(color: AppTheme.errorRed, fontSize: 13)),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;

    final sourcePath = result.files.single.path!;
    final fileName = result.files.single.name;

    try {
      // Copy to app-internal storage so the alarm background service can
      // always access it regardless of external-storage permissions.
      final appDir = await getApplicationDocumentsDirectory();
      final tonesDir = Directory('${appDir.path}/alarm_tones');
      if (!await tonesDir.exists()) await tonesDir.create(recursive: true);
      final destPath = '${tonesDir.path}/$fileName';
      await File(sourcePath).copy(destPath);
      if (mounted) setState(() => _audioPath = destPath);
    } catch (_) {
      // Fallback: use the original path (best-effort)
      if (mounted) setState(() => _audioPath = sourcePath);
    }
  }

  Widget _buildChallengesSection() {
    final challengeInfo = [
      (ChallengeType.math, '➗', 'Math Challenge',
          'Solve random math problems'),
      (ChallengeType.writing, '✍️', 'Writing Challenge',
          'Retype a paragraph accurately'),
      (ChallengeType.memory, '🧠', 'Memory Recall',
          'Remember and recall a sequence'),
      (ChallengeType.pattern, '🔷', 'Pattern Recognition',
          'Find the next number in a pattern'),
      (ChallengeType.physical, '🚶', 'Physical Activity',
          'Take steps or shake the phone'),
    ];

    return _SectionCard(
      title: 'Wake-Up Challenges',
      subtitle: 'Select at least one',
      child: Column(
        children: challengeInfo.map((info) {
          final (type, emoji, name, desc) = info;
          final selected = _challenges.contains(type);
          return GestureDetector(
            onTap: () {
              setState(() {
                if (selected) {
                  if (_challenges.length > 1) _challenges.remove(type);
                } else {
                  _challenges.add(type);
                }
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.saffronGlow
                    : AppTheme.deepBlue,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? AppTheme.saffron
                      : AppTheme.borderBlue,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            color: selected
                                ? AppTheme.saffronLight
                                : AppTheme.ivory,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          desc,
                          style: const TextStyle(
                              color: AppTheme.ivoryDim, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color:
                        selected ? AppTheme.saffron : AppTheme.borderBlue,
                    size: 22,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMathSettings() {
    return _SectionCard(
      title: '➗ Math Difficulty',
      child: Row(
        children: MathDifficulty.values.map((d) {
          final sel = _mathDifficulty == d;
          final labels = {
            MathDifficulty.easy: ('Easy', '12 + 8'),
            MathDifficulty.medium: ('Medium', '23 × 7'),
            MathDifficulty.hard: ('Hard', '(45×3)−27÷3'),
          };
          final (name, ex) = labels[d]!;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _mathDifficulty = d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: sel ? AppTheme.saffronGlow : AppTheme.deepBlue,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel ? AppTheme.saffron : AppTheme.borderBlue,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: sel ? AppTheme.saffron : AppTheme.ivory,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ex,
                      style: const TextStyle(
                          color: AppTheme.ivoryDim, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWritingSettings() {
    return _SectionCard(
      title: '✍️ Writing Challenge — Daily Teachings',
      subtitle: 'Two teachings from the Masters are selected each day in sequence. '
          'You retype them at wake-up to dismiss the alarm.',
      child: FutureBuilder<(DailyQuote, DailyQuote)>(
        future: QuoteService.getTodayPair(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: CircularProgressIndicator(color: AppTheme.saffron),
              ),
            );
          }
          final (q1, q2) = snap.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _QuotePreviewTile(quote: q1, label: "Today's 1st Teaching"),
              const SizedBox(height: 10),
              _QuotePreviewTile(quote: q2, label: "Today's 2nd Teaching"),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.saffronGlow,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.saffron.withOpacity(0.5)),
                ),
                child: const Text(
                  'Discipline is the bedrock of Success.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.saffron,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Teachings rotate through all 21 masters daily and restart from the beginning after the full cycle.',
                style: TextStyle(color: AppTheme.ivoryDim, fontSize: 11),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPhysicalSettings() {
    return _SectionCard(
      title: '🚶 Steps Required',
      child: Column(
        children: [
          Text(
            '$_physicalSteps steps',
            style: TextStyle(
              color: AppTheme.saffron,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          Slider(
            value: _physicalSteps.toDouble(),
            min: 10,
            max: 100,
            divisions: 9,
            activeColor: AppTheme.saffron,
            inactiveColor: AppTheme.borderBlue,
            onChanged: (v) => setState(() => _physicalSteps = v.round()),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAlarm() async {
    if (_challenges.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one challenge'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    final provider = context.read<AlarmProvider>();
    final alarm = AlarmModel(
      id: widget.alarm?.id ?? provider.generateId(),
      label: _labelCtrl.text.trim().isEmpty ? 'Alarm' : _labelCtrl.text.trim(),
      hour: _hour,
      minute: _minute,
      repeatDays: _repeatDays,
      isEnabled: true,
      audioPath: _audioPath,
      challenges: _challenges,
      mathDifficulty: _mathDifficulty,
      writingPrompt: _writingCtrl.text.trim(),
      memorySequence: _memorySequence,
      physicalSteps: _physicalSteps,
    );

    try {
      if (_isEditing) {
        await provider.updateAlarm(alarm);
      } else {
        await provider.addAlarm(alarm);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save alarm: $e'),
          backgroundColor: AppTheme.errorRed,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }
}

class _SectionCard extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget child;

  const _SectionCard({this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderBlue),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: TextStyle(
                color: AppTheme.ivory,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(color: AppTheme.ivoryDim, fontSize: 12),
              ),
            ],
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

/// Compact preview tile shown in the alarm editor for one daily quote.
class _QuotePreviewTile extends StatelessWidget {
  final DailyQuote quote;
  final String label;
  const _QuotePreviewTile({required this.quote, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.deepBlue,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderBlue),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.saffron,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${quote.master}  •  ${quote.sourceTeaching}',
            style: const TextStyle(
              color: AppTheme.ivoryDim,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '"${quote.original}"',
            style: const TextStyle(
              color: AppTheme.ivory,
              fontSize: 12,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            quote.motivationalContent,
            style: const TextStyle(
              color: AppTheme.challengeTeal,
              fontSize: 11,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int max;
  final ValueChanged<int> onChanged;

  const _TimeField({
    required this.label,
    required this.controller,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 2,
        style: const TextStyle(
          color: AppTheme.ivory,
          fontSize: 32,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          counterText: '',
          labelText: label,
          labelStyle: const TextStyle(color: AppTheme.ivoryDim, fontSize: 13),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.borderBlue),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.saffron, width: 2),
          ),
        ),
        onChanged: (val) {
          final n = int.tryParse(val);
          if (n != null && n >= 0 && n <= max) {
            onChanged(n);
          } else if (val.isEmpty) {
            onChanged(0);
          } else {
            // Clamp to max
            controller.text = max.toString().padLeft(2, '0');
            controller.selection = TextSelection.collapsed(
              offset: controller.text.length,
            );
            onChanged(max);
          }
        },
      ),
    );
  }
}
