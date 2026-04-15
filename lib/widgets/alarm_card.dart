import 'package:flutter/material.dart';
import '../models/alarm_model.dart';
import '../utils/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';

class AlarmCard extends StatelessWidget {
  final AlarmModel alarm;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onLongPress;

  const AlarmCard({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = alarm.isEnabled;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: isEnabled ? 1.0 : 0.55,
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBlue,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isEnabled
                  ? AppTheme.saffron.withOpacity(0.25)
                  : AppTheme.borderBlue,
              width: 1,
            ),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: AppTheme.saffron.withOpacity(0.07),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // Time block
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          alarm.displayHour +
                              ':' +
                              alarm.minute.toString().padLeft(2, '0'),
                          style: GoogleFonts.cormorantGaramond(
                            color: isEnabled
                                ? AppTheme.ivory
                                : AppTheme.ivoryDim,
                            fontSize: 44,
                            fontWeight: FontWeight.w300,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            alarm.periodString,
                            style: TextStyle(
                              color: isEnabled
                                  ? AppTheme.saffron
                                  : AppTheme.ivoryDim,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alarm.label,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: isEnabled
                                ? AppTheme.ivory
                                : AppTheme.ivoryDim,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.repeat_rounded,
                            size: 14, color: AppTheme.ivoryDim),
                        const SizedBox(width: 4),
                        Text(
                          alarm.repeatLabel,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildChallengePills(),
                  ],
                ),
              ),
              // Toggle + delete
              Column(
                children: [
                  Switch(
                    value: isEnabled,
                    onChanged: (_) => onToggle(),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onDelete,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.delete_outline_rounded,
                          color: AppTheme.errorRed, size: 18),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChallengePills() {
    final challengeData = {
      ChallengeType.math: ('➗', 'Math'),
      ChallengeType.writing: ('✍️', 'Write'),
      ChallengeType.memory: ('🧠', 'Memory'),
      ChallengeType.pattern: ('🔷', 'Pattern'),
      ChallengeType.physical: ('🚶', 'Move'),
    };

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: alarm.challenges.map((c) {
        final data = challengeData[c]!;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.saffronGlow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppTheme.saffron.withOpacity(0.4), width: 0.5),
          ),
          child: Text(
            '${data.$1} ${data.$2}',
            style: const TextStyle(
              color: AppTheme.saffronLight,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }
}
