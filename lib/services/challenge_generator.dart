import 'dart:math';
import '../models/alarm_model.dart';

class MathChallenge {
  final String question;
  final int answer;
  final MathDifficulty difficulty;

  const MathChallenge({
    required this.question,
    required this.answer,
    required this.difficulty,
  });
}

class PatternChallenge {
  final List<int> sequence;
  final int answer;
  final String hint;

  const PatternChallenge({
    required this.sequence,
    required this.answer,
    required this.hint,
  });
}

class ChallengeGenerator {
  static final _rng = Random();

  // -------- Math --------
  static MathChallenge generateMath(MathDifficulty difficulty) {
    switch (difficulty) {
      case MathDifficulty.easy:
        return _easyMath();
      case MathDifficulty.medium:
        return _mediumMath();
      case MathDifficulty.hard:
        return _hardMath();
    }
  }

  static MathChallenge _easyMath() {
    final ops = ['+', '-'];
    final op = ops[_rng.nextInt(ops.length)];
    final a = _rng.nextInt(30) + 5;
    final b = _rng.nextInt(20) + 1;
    switch (op) {
      case '+':
        return MathChallenge(
          question: '$a + $b = ?',
          answer: a + b,
          difficulty: MathDifficulty.easy,
        );
      case '-':
        final big = max(a, b);
        final small = min(a, b);
        return MathChallenge(
          question: '$big − $small = ?',
          answer: big - small,
          difficulty: MathDifficulty.easy,
        );
      default:
        return MathChallenge(
          question: '$a + $b = ?',
          answer: a + b,
          difficulty: MathDifficulty.easy,
        );
    }
  }

  static MathChallenge _mediumMath() {
    final ops = ['×', '+×', '-×'];
    final op = ops[_rng.nextInt(ops.length)];
    switch (op) {
      case '×':
        final a = _rng.nextInt(12) + 3;
        final b = _rng.nextInt(10) + 2;
        return MathChallenge(
          question: '$a × $b = ?',
          answer: a * b,
          difficulty: MathDifficulty.medium,
        );
      case '+×':
        final a = _rng.nextInt(20) + 5;
        final b = _rng.nextInt(8) + 2;
        final c = _rng.nextInt(15) + 3;
        return MathChallenge(
          question: '$a + $b × $c = ?',
          answer: a + b * c,
          difficulty: MathDifficulty.medium,
        );
      default:
        final a = _rng.nextInt(15) + 10;
        final b = _rng.nextInt(8) + 2;
        final c = _rng.nextInt(10) + 3;
        return MathChallenge(
          question: '($a − $b) × $c = ?',
          answer: (a - b) * c,
          difficulty: MathDifficulty.medium,
        );
    }
  }

  static MathChallenge _hardMath() {
    final a = _rng.nextInt(30) + 20;
    final b = _rng.nextInt(12) + 3;
    final c = _rng.nextInt(20) + 5;
    final d = _rng.nextInt(6) + 2;
    // ensure d divides c cleanly
    final adjustedC = c - (c % d) + d;
    return MathChallenge(
      question: '($a × $b) − $adjustedC ÷ $d = ?',
      answer: (a * b) - (adjustedC ~/ d),
      difficulty: MathDifficulty.hard,
    );
  }

  // -------- Pattern --------
  static PatternChallenge generatePattern() {
    final type = _rng.nextInt(4);
    switch (type) {
      case 0: // Arithmetic
        final start = _rng.nextInt(10) + 1;
        final step = _rng.nextInt(7) + 2;
        final seq = List.generate(4, (i) => start + i * step);
        return PatternChallenge(
          sequence: seq,
          answer: start + 4 * step,
          hint: 'Add $step each time',
        );
      case 1: // Geometric
        final base = _rng.nextInt(3) + 2;
        final seq = List.generate(4, (i) => pow(base, i + 1).toInt());
        return PatternChallenge(
          sequence: seq,
          answer: pow(base, 5).toInt(),
          hint: 'Multiply by $base each time',
        );
      case 2: // Fibonacci-style
        final a = _rng.nextInt(5) + 1;
        final b = _rng.nextInt(5) + 1;
        final seq = [a, b, a + b, a + b * 2 + a];
        seq[3] = seq[1] + seq[2];
        final next = seq[2] + seq[3];
        return PatternChallenge(
          sequence: seq,
          answer: next,
          hint: 'Each number is sum of previous two',
        );
      default: // Squares
        final offset = _rng.nextInt(4) + 1;
        final seq = List.generate(4, (i) => pow(i + offset, 2).toInt());
        return PatternChallenge(
          sequence: seq,
          answer: pow(4 + offset, 2).toInt(),
          hint: 'Squares of consecutive numbers',
        );
    }
  }

  // -------- Memory Sequence --------
  static List<String> generateMemorySequence({int length = 5}) {
    final pool = [
      'Sun', 'Moon', 'Star', 'Fire', 'Wind',
      'Rain', 'Tree', 'Bird', 'Lake', 'Rock',
      'Joy', 'Hope', 'Dawn', 'Dusk', 'Wave',
    ];
    pool.shuffle(_rng);
    return pool.take(length).toList();
  }

  static List<int> generateNumberSequence({int length = 6}) {
    return List.generate(length, (_) => _rng.nextInt(9) + 1);
  }

  // -------- Motivational quotes --------
  static String get motivationalQuote {
    final quotes = [
      'उत्तिष्ठ! जागृत! — Arise! Awaken!',
      'The early morning has gold in its mouth.',
      'Brahma Muhurta — the sacred hour of creation.',
      'Your body follows where your mind leads.',
      'Each morning is a fresh start. Claim it.',
      'Conquer the alarm, conquer the day.',
      'विजयी भव — May you be victorious!',
      'The universe rewards those who rise early.',
    ];
    return quotes[_rng.nextInt(quotes.length)];
  }
}
