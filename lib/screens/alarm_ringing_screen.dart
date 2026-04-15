import 'dart:async';
import 'dart:math';
import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm_model.dart';
import '../services/alarm_scheduler.dart';
import '../services/challenge_generator.dart';
import '../services/quote_service.dart';
import '../utils/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';

const _kRingingAlarmKey = 'ringing_alarm_id';

class AlarmRingingScreen extends StatefulWidget {
  final AlarmModel alarm;
  const AlarmRingingScreen({super.key, required this.alarm});

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen>
    with TickerProviderStateMixin {
  late AnimationController _ringCtrl;
  late AnimationController _successCtrl;
  late Animation<double> _ringAnim;
  late Animation<double> _successAnim;

  int _currentChallengeIndex = 0;
  late List<ChallengeType> _challengeQueue;
  bool _challengeComplete = false;
  String? _errorMessage;
  bool _showHint = false;

  // Math challenge — requires 5 correct answers
  MathChallenge? _mathChallenge;
  final _mathCtrl = TextEditingController();
  int _mathSolved = 0;
  static const _mathRequired = 5;

  // Writing challenge — populated from daily quotes
  final _writingCtrl = TextEditingController();
  String? _writingPrompt;          // the full text the user must retype
  DailyQuote? _writingQuote1;      // for structured display
  DailyQuote? _writingQuote2;

  // Memory challenge
  List<String>? _memSeq;
  bool _showingSequence = true;
  Timer? _memTimer;
  List<String> _memInputs = [];

  // Pattern challenge
  PatternChallenge? _patternChallenge;
  final _patternCtrl = TextEditingController();

  // Physical challenge
  int _stepCount = 0;
  StreamSubscription? _accelSub;
  double _lastMag = 0;
  DateTime _lastStepTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Mark this alarm as actively ringing so main.dart can reopen the screen
    // if the user kills the app before completing the challenge.
    SharedPreferences.getInstance().then(
      (p) => p.setInt(_kRingingAlarmKey, widget.alarm.id),
    );
    // Keep screen on
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _ringAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _ringCtrl, curve: Curves.easeInOut),
    );

    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _successAnim = CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut);

    _challengeQueue = List.from(widget.alarm.challenges);

    // Pre-load daily quotes so writing challenge is ready immediately.
    if (_challengeQueue.contains(ChallengeType.writing)) {
      QuoteService.getTodayPair().then((pair) {
        final (q1, q2) = pair;
        if (mounted) {
          setState(() {
            _writingQuote1 = q1;
            _writingQuote2 = q2;
            _writingPrompt = QuoteService.buildTypingTarget(q1, q2);
          });
        }
      });
    }

    _initCurrentChallenge();
  }

  void _initCurrentChallenge() {
    if (_currentChallengeIndex >= _challengeQueue.length) {
      _handleAllChallengesComplete();
      return;
    }
    setState(() {
      _errorMessage = null;
      _showHint = false;
    });

    final type = _challengeQueue[_currentChallengeIndex];
    switch (type) {
      case ChallengeType.math:
        _mathChallenge = ChallengeGenerator.generateMath(
            widget.alarm.mathDifficulty);
        _mathCtrl.clear();
        _mathSolved = 0;
      case ChallengeType.writing:
        _writingCtrl.clear();
      case ChallengeType.memory:
        _memSeq = widget.alarm.memorySequence ??
            ChallengeGenerator.generateMemorySequence();
        _showingSequence = true;
        _memInputs = [];
        _memTimer = Timer(const Duration(seconds: 5), () {
          if (mounted) setState(() => _showingSequence = false);
        });
      case ChallengeType.pattern:
        _patternChallenge = ChallengeGenerator.generatePattern();
        _patternCtrl.clear();
      case ChallengeType.physical:
        _stepCount = 0;
        _startStepCounter();
    }
  }

  void _startStepCounter() {
    _accelSub = accelerometerEventStream().listen((event) {
      final mag =
          sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      final diff = (mag - _lastMag).abs();
      final now = DateTime.now();
      if (diff > 3.0 &&
          now.difference(_lastStepTime).inMilliseconds > 400) {
        setState(() {
          _stepCount++;
          _lastStepTime = now;
        });
        if (_stepCount >= widget.alarm.physicalSteps) {
          _accelSub?.cancel();
          _verifyCurrentChallenge();
        }
      }
      _lastMag = mag;
    });
  }

  // ── Text similarity helpers ────────────────────────────────────────────────

  /// Collapses all whitespace runs to a single space and lowercases.
  static String _normalize(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Returns a value in [0, 1]: 1.0 = identical, 0.0 = completely different.
  /// Uses Levenshtein distance normalised by the longer string's length.
  static double _textSimilarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final maxLen = max(a.length, b.length);
    return 1.0 - _levenshtein(a, b) / maxLen;
  }

  static int _levenshtein(String a, String b) {
    final m = a.length, n = b.length;
    var prev = List.generate(n + 1, (i) => i);
    var curr = List.filled(n + 1, 0);
    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        curr[j] = a[i - 1] == b[j - 1]
            ? prev[j - 1]
            : 1 + [prev[j - 1], prev[j], curr[j - 1]].reduce(min);
      }
      final swap = prev; prev = curr; curr = swap;
    }
    return prev[n];
  }

  // ──────────────────────────────────────────────────────────────────────────

  void _verifyCurrentChallenge() {
    final type = _challengeQueue[_currentChallengeIndex];
    bool correct = false;
    String? error;

    switch (type) {
      case ChallengeType.math:
        final input = int.tryParse(_mathCtrl.text.trim());
        correct = input == _mathChallenge?.answer;
        if (correct) {
          _mathSolved++;
          if (_mathSolved < _mathRequired) {
            // Generate next question, don't advance to next challenge yet
            _mathChallenge = ChallengeGenerator.generateMath(widget.alarm.mathDifficulty);
            _mathCtrl.clear();
            setState(() => _errorMessage = null);
            return; // skip the advance-challenge logic below
          }
        } else {
          error = 'Incorrect! Try again.';
        }

      case ChallengeType.writing:
        final target = _writingPrompt ?? '';
        final normInput = _normalize(_writingCtrl.text);
        final normTarget = _normalize(target);
        final similarity = _textSimilarity(normInput, normTarget);
        correct = similarity >= 0.98;
        if (!correct) {
          final pct = (similarity * 100).round();
          error = 'Not quite right — $pct% match. Keep trying!';
        }

      case ChallengeType.memory:
        final target = _memSeq ?? [];
        correct = _memInputs.length == target.length &&
            _memInputs
                .asMap()
                .entries
                .every((e) =>
                    e.value.toLowerCase() ==
                    target[e.key].toLowerCase());
        if (!correct) error = 'Sequence incorrect. Try again.';

      case ChallengeType.pattern:
        final input = int.tryParse(_patternCtrl.text.trim());
        correct = input == _patternChallenge?.answer;
        if (!correct) error = 'Wrong answer. Think carefully.';

      case ChallengeType.physical:
        correct = _stepCount >= widget.alarm.physicalSteps;
        if (!correct) {
          error =
              '$_stepCount / ${widget.alarm.physicalSteps} steps. Keep moving!';
        }
    }

    if (correct) {
      _successCtrl.forward(from: 0);
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          setState(() {
            _currentChallengeIndex++;
          });
          _initCurrentChallenge();
        }
      });
    } else {
      setState(() => _errorMessage = error);
      HapticFeedback.heavyImpact();
    }
  }

  void _handleAllChallengesComplete() {
    setState(() => _challengeComplete = true);
    _ringCtrl.stop();

    // Stop the base ID and all day-based IDs for this alarm.
    Alarm.stop(widget.alarm.id);
    for (int day = 0; day < 7; day++) {
      Alarm.stop(widget.alarm.id * 10 + day);
    }

    // If this is a repeating alarm, immediately reschedule the next occurrences
    // so future days are not lost. scheduleAlarm() is idempotent — Alarm.set()
    // deduplicates by ID before re-adding.
    if (widget.alarm.isEnabled &&
        widget.alarm.repeatDays.any((d) => d)) {
      AlarmScheduler.scheduleAlarm(widget.alarm);
    }

    // Clear the persisted ringing state — challenges are done, no need to reopen.
    SharedPreferences.getInstance().then((p) => p.remove(_kRingingAlarmKey));
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        Navigator.pop(context);
      }
    });
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    _successCtrl.dispose();
    _mathCtrl.dispose();
    _writingCtrl.dispose();
    _patternCtrl.dispose();
    _memTimer?.cancel();
    _accelSub?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_challengeComplete) return _buildSuccessScreen();

    return PopScope(
      canPop: false,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: AppTheme.midnightBlue,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 20),
                        _buildProgressBar(),
                        const SizedBox(height: 24),
                        Expanded(child: _buildCurrentChallenge()),
                        const SizedBox(height: 12),
                        if (_errorMessage != null) _buildErrorMessage(),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return AnimatedBuilder(
      animation: _ringAnim,
      builder: (_, child) => Transform.scale(
        scale: _ringAnim.value,
        child: child,
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.saffronGlow,
              border: Border.all(color: AppTheme.saffron, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.saffron.withOpacity(0.4),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Center(
              child: Text(
                'ॐ',
                style: GoogleFonts.tiroDevanagariHindi(
                  color: AppTheme.saffron,
                  fontSize: 36,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.alarm.label,
            style: GoogleFonts.cormorantGaramond(
              color: AppTheme.ivory,
              fontSize: 28,
              fontWeight: FontWeight.w300,
            ),
          ),
          Text(
            widget.alarm.timeString,
            style: const TextStyle(
              color: AppTheme.saffron,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ChallengeGenerator.motivationalQuote,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.ivoryDim,
              fontSize: 13,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final total = _challengeQueue.length;
    final done = _currentChallengeIndex;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Challenge ${done + 1} of $total',
              style: const TextStyle(color: AppTheme.ivoryDim, fontSize: 12),
            ),
            Text(
              '${((done / total) * 100).round()}%',
              style:
                  const TextStyle(color: AppTheme.saffron, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: done / total,
            backgroundColor: AppTheme.borderBlue,
            valueColor: const AlwaysStoppedAnimation(AppTheme.saffron),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentChallenge() {
    if (_currentChallengeIndex >= _challengeQueue.length) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.saffron));
    }
    final type = _challengeQueue[_currentChallengeIndex];
    switch (type) {
      case ChallengeType.math:
        return _buildMathChallenge();
      case ChallengeType.writing:
        return _buildWritingChallenge();
      case ChallengeType.memory:
        return _buildMemoryChallenge();
      case ChallengeType.pattern:
        return _buildPatternChallenge();
      case ChallengeType.physical:
        return _buildPhysicalChallenge();
    }
  }

  Widget _buildMathChallenge() {
    if (_mathChallenge == null) return const SizedBox();
    return _ChallengeCard(
      icon: '➗',
      title: 'Solve this problem',
      child: Column(
        children: [
          // Progress dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_mathRequired, (i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < _mathSolved ? AppTheme.successGreen : AppTheme.borderBlue,
                border: Border.all(
                  color: i == _mathSolved ? AppTheme.saffron : Colors.transparent,
                  width: 2,
                ),
              ),
            )),
          ),
          const SizedBox(height: 6),
          Text(
            '${_mathSolved + 1} of $_mathRequired',
            style: const TextStyle(color: AppTheme.ivoryDim, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Text(
            _mathChallenge!.question,
            style: GoogleFonts.cormorantGaramond(
              color: AppTheme.saffron,
              fontSize: 48,
              fontWeight: FontWeight.w300,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _mathCtrl,
            style: GoogleFonts.nunitoSans(
                color: AppTheme.ivory, fontSize: 28, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: 'Your answer',
              suffixIcon: IconButton(
                icon: const Icon(Icons.keyboard_hide_rounded, color: AppTheme.ivoryDim),
                onPressed: () => FocusScope.of(context).unfocus(),
              ),
            ),
            onSubmitted: (_) => _verifyCurrentChallenge(),
          ),
          const SizedBox(height: 16),
          _SubmitButton(onPressed: _verifyCurrentChallenge),
        ],
      ),
    );
  }

  Widget _buildWritingChallenge() {
    // While quotes are still loading, show a spinner.
    if (_writingPrompt == null) {
      return const _ChallengeCard(
        icon: '✍️',
        title: 'Loading today\'s teaching…',
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: CircularProgressIndicator(color: AppTheme.saffron),
          ),
        ),
      );
    }

    // ── Split-panel layout ────────────────────────────────────────────────────
    // Top  : scrollable reference (all 4 quote fields + typing target box).
    // Bottom: fixed input area that never scrolls away.
    // A GestureDetector absorbs taps inside the card so the outer
    // GestureDetector(unfocus) doesn't fire while the user reads the reference.
    return GestureDetector(
      onTap: () {}, // absorb taps; keep the TextField focused
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.cardBlue,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.saffron.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.saffron.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Card header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                children: [
                  const Text('✍️', style: TextStyle(fontSize: 34)),
                  const SizedBox(height: 6),
                  const Text(
                    'Type today\'s teachings',
                    style: TextStyle(
                      color: AppTheme.saffronLight,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Scroll up to read · Type the motivational lines + closing',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.ivoryDim, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Divider(color: AppTheme.borderBlue, height: 18),

            // ── Scrollable reference ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _QuoteBlock(quote: _writingQuote1!),
                    const SizedBox(height: 10),
                    _QuoteBlock(quote: _writingQuote2!),
                    const SizedBox(height: 10),
                    // Highlighted box showing exactly what to type
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.saffronGlow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.saffron),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '✏️  What to type:',
                            style: TextStyle(
                              color: AppTheme.saffron,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _writingPrompt!,
                            style: const TextStyle(
                              color: AppTheme.ivory,
                              fontSize: 12,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),

            // ── Fixed input section ──
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              decoration: const BoxDecoration(
                color: AppTheme.deepBlue,
                border: Border(top: BorderSide(color: AppTheme.borderBlue)),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _writingCtrl,
                    style: const TextStyle(color: AppTheme.ivory, fontSize: 14),
                    maxLines: 4,
                    minLines: 3,
                    autofocus: true,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: 'Type here…',
                      suffixIcon: IconButton(
                        icon: const Icon(
                          Icons.keyboard_hide_rounded,
                          color: AppTheme.ivoryDim,
                        ),
                        onPressed: () => FocusScope.of(context).unfocus(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SubmitButton(onPressed: _verifyCurrentChallenge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemoryChallenge() {
    if (_showingSequence) {
      return _ChallengeCard(
        icon: '🧠',
        title: 'Memorize this sequence',
        child: Column(
          children: [
            const Text(
              'You have 5 seconds — remember!',
              style: TextStyle(color: AppTheme.ivoryDim, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: (_memSeq ?? []).map((word) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.saffronGlow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.saffron),
                ),
                child: Text(
                  word,
                  style: const TextStyle(
                    color: AppTheme.saffron,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              )).toList(),
            ),
          ],
        ),
      );
    }

    return _ChallengeCard(
      icon: '🧠',
      title: 'What was the sequence?',
      child: Column(
        children: [
          const Text(
            'Type each word separated by spaces',
            style: TextStyle(color: AppTheme.ivoryDim, fontSize: 13),
          ),
          const SizedBox(height: 16),
          TextField(
            autofocus: true,
            style: const TextStyle(color: AppTheme.ivory, fontSize: 16),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: 'Word1 Word2 Word3...',
              suffixIcon: IconButton(
                icon: const Icon(Icons.keyboard_hide_rounded, color: AppTheme.ivoryDim),
                onPressed: () => FocusScope.of(context).unfocus(),
              ),
            ),
            onChanged: (val) {
              _memInputs = val.trim().split(' ').where((s) => s.isNotEmpty).toList();
            },
            onSubmitted: (_) => _verifyCurrentChallenge(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _memTimer?.cancel();
                      _memSeq = ChallengeGenerator.generateMemorySequence();
                      _showingSequence = true;
                      _memInputs = [];
                      _errorMessage = null;
                      _memTimer = Timer(const Duration(seconds: 5), () {
                        if (mounted) setState(() => _showingSequence = false);
                      });
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('New'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.ivoryDim,
                    side: const BorderSide(color: AppTheme.borderBlue),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _SubmitButton(onPressed: _verifyCurrentChallenge),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPatternChallenge() {
    if (_patternChallenge == null) return const SizedBox();
    return _ChallengeCard(
      icon: '🔷',
      title: 'What comes next?',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ..._patternChallenge!.sequence.map((n) => Container(
                margin: const EdgeInsets.all(6),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.cardBlue,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderBlue),
                ),
                child: Center(
                  child: Text(
                    '$n',
                    style: const TextStyle(
                      color: AppTheme.ivory,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )),
              const SizedBox(width: 6),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.saffronGlow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.saffron, width: 2),
                ),
                child: const Center(
                  child: Text(
                    '?',
                    style: TextStyle(
                      color: AppTheme.saffron,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_showHint)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '💡 Hint: ${_patternChallenge!.hint}',
                style: const TextStyle(
                    color: AppTheme.challengeTeal, fontSize: 13),
              ),
            ),
          TextField(
            controller: _patternCtrl,
            autofocus: true,
            style: GoogleFonts.nunitoSans(
                color: AppTheme.ivory, fontSize: 28, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: 'Next number',
              suffixIcon: IconButton(
                icon: const Icon(Icons.keyboard_hide_rounded, color: AppTheme.ivoryDim),
                onPressed: () => FocusScope.of(context).unfocus(),
              ),
            ),
            onSubmitted: (_) => _verifyCurrentChallenge(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _patternChallenge = ChallengeGenerator.generatePattern();
                      _patternCtrl.clear();
                      _showHint = false;
                      _errorMessage = null;
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('New'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.ivoryDim,
                    side: const BorderSide(color: AppTheme.borderBlue),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton(
                  onPressed: () => setState(() => _showHint = true),
                  child: const Text('Hint', style: TextStyle(color: AppTheme.ivoryDim)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _SubmitButton(onPressed: _verifyCurrentChallenge),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhysicalChallenge() {
    final target = widget.alarm.physicalSteps;
    final progress = (_stepCount / target).clamp(0.0, 1.0);
    return _ChallengeCard(
      icon: '🚶',
      title: 'Get Moving!',
      child: Column(
        children: [
          Text(
            'Take $target steps to dismiss',
            style: const TextStyle(color: AppTheme.ivoryDim, fontSize: 14),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 160,
            height: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 160,
                  height: 160,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 10,
                    backgroundColor: AppTheme.borderBlue,
                    valueColor:
                        const AlwaysStoppedAnimation(AppTheme.saffron),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$_stepCount',
                      style: GoogleFonts.cormorantGaramond(
                        color: AppTheme.saffron,
                        fontSize: 52,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    Text(
                      'of $target',
                      style: const TextStyle(
                          color: AppTheme.ivoryDim, fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _stepCount == 0
                ? '🏃 Start walking!'
                : 'Great! Keep going...',
            style: TextStyle(
              color: AppTheme.ivory,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.errorRed.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.errorRed.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_rounded, color: AppTheme.errorRed, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: AppTheme.errorRed, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessScreen() {
    return Scaffold(
      backgroundColor: AppTheme.midnightBlue,
      body: Center(
        child: ScaleTransition(
          scale: _successAnim,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.successGreen.withOpacity(0.2),
                  border:
                      Border.all(color: AppTheme.successGreen, width: 3),
                ),
                child: const Center(
                  child: Text('🌅', style: TextStyle(fontSize: 52)),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Arise, Awakened One!',
                style: GoogleFonts.cormorantGaramond(
                  color: AppTheme.ivory,
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You conquered the challenge.\nMake this day count.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.ivoryDim, fontSize: 16, height: 1.6),
              ),
              const SizedBox(height: 16),
              Text(
                'जय हो! 🙏',
                style: GoogleFonts.tiroDevanagariHindi(
                  color: AppTheme.saffron,
                  fontSize: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Displays one DailyQuote with all four fields: master, source, original, motivational.
class _QuoteBlock extends StatelessWidget {
  final DailyQuote quote;
  const _QuoteBlock({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.deepBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderBlue),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Master + source
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🪔 ', style: TextStyle(fontSize: 14)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quote.master,
                      style: GoogleFonts.cormorantGaramond(
                        color: AppTheme.saffron,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      quote.sourceTeaching,
                      style: const TextStyle(
                        color: AppTheme.ivoryDim,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Original quote
          Text(
            '"${quote.original}"',
            style: const TextStyle(
              color: AppTheme.ivory,
              fontSize: 13,
              height: 1.5,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 6),
          // Motivational content
          Text(
            quote.motivationalContent,
            style: const TextStyle(
              color: AppTheme.challengeTeal,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final String icon;
  final String title;
  final Widget child;

  const _ChallengeCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardBlue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.saffron.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.saffron.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.saffronLight,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _SubmitButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 52),
        backgroundColor: AppTheme.saffron,
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_rounded, size: 20),
          SizedBox(width: 8),
          Text('Submit Answer'),
        ],
      ),
    );
  }
}
