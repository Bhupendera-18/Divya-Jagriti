import 'dart:convert';

enum ChallengeType {
  math,
  writing,
  memory,
  pattern,
  physical,
}

enum MathDifficulty { easy, medium, hard }

class AlarmModel {
  final int id;
  final String label;
  final int hour;
  final int minute;
  final List<bool> repeatDays; // [Sun, Mon, Tue, Wed, Thu, Fri, Sat]
  final bool isEnabled;
  final String? audioPath; // null = default tone
  final List<ChallengeType> challenges;
  final MathDifficulty mathDifficulty;
  final String? writingPrompt; // paragraph to retype
  final List<String>? memorySequence; // words/numbers to memorize
  final int physicalSteps; // steps required

  AlarmModel({
    required this.id,
    required this.label,
    required this.hour,
    required this.minute,
    required this.repeatDays,
    this.isEnabled = true,
    this.audioPath,
    required this.challenges,
    this.mathDifficulty = MathDifficulty.medium,
    this.writingPrompt,
    this.memorySequence,
    this.physicalSteps = 20,
  });

  String get timeString {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get periodString => hour < 12 ? 'AM' : 'PM';

  String get displayHour {
    final h = hour % 12;
    return (h == 0 ? 12 : h).toString();
  }

  String get repeatLabel {
    if (repeatDays.every((d) => d)) return 'Every Day';
    if (repeatDays.every((d) => !d)) return 'Once';
    final dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final active = <String>[];
    for (int i = 0; i < 7; i++) {
      if (repeatDays[i]) active.add(dayNames[i]);
    }
    if (active.length == 5 &&
        !repeatDays[0] &&
        !repeatDays[6]) return 'Weekdays';
    if (active.length == 2 && repeatDays[0] && repeatDays[6]) return 'Weekends';
    return active.join(', ');
  }

  AlarmModel copyWith({
    int? id,
    String? label,
    int? hour,
    int? minute,
    List<bool>? repeatDays,
    bool? isEnabled,
    String? audioPath,
    List<ChallengeType>? challenges,
    MathDifficulty? mathDifficulty,
    String? writingPrompt,
    List<String>? memorySequence,
    int? physicalSteps,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      label: label ?? this.label,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      repeatDays: repeatDays ?? this.repeatDays,
      isEnabled: isEnabled ?? this.isEnabled,
      audioPath: audioPath ?? this.audioPath,
      challenges: challenges ?? this.challenges,
      mathDifficulty: mathDifficulty ?? this.mathDifficulty,
      writingPrompt: writingPrompt ?? this.writingPrompt,
      memorySequence: memorySequence ?? this.memorySequence,
      physicalSteps: physicalSteps ?? this.physicalSteps,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'hour': hour,
      'minute': minute,
      'repeatDays': jsonEncode(repeatDays),
      'isEnabled': isEnabled ? 1 : 0,
      'audioPath': audioPath,
      'challenges': jsonEncode(challenges.map((c) => c.index).toList()),
      'mathDifficulty': mathDifficulty.index,
      'writingPrompt': writingPrompt,
      'memorySequence':
          memorySequence != null ? jsonEncode(memorySequence) : null,
      'physicalSteps': physicalSteps,
    };
  }

  factory AlarmModel.fromMap(Map<String, dynamic> map) {
    final challengeIndices =
        List<int>.from(jsonDecode(map['challenges'] as String));
    final memSeqRaw = map['memorySequence'];

    return AlarmModel(
      id: map['id'] as int,
      label: map['label'] as String,
      hour: map['hour'] as int,
      minute: map['minute'] as int,
      repeatDays:
          List<bool>.from(jsonDecode(map['repeatDays'] as String)),
      isEnabled: (map['isEnabled'] as int) == 1,
      audioPath: map['audioPath'] as String?,
      challenges:
          challengeIndices.map((i) => ChallengeType.values[i]).toList(),
      mathDifficulty: MathDifficulty.values[map['mathDifficulty'] as int],
      writingPrompt: map['writingPrompt'] as String?,
      memorySequence:
          memSeqRaw != null ? List<String>.from(jsonDecode(memSeqRaw)) : null,
      physicalSteps: map['physicalSteps'] as int? ?? 20,
    );
  }
}
