import 'dart:convert';
import 'package:flutter/services.dart';

/// A single teaching entry from the discipline_morning_quotes.json.
class DailyQuote {
  final int id;
  final String master;
  final String sourceTeaching;
  final String original;
  final String motivationalContent;

  const DailyQuote({
    required this.id,
    required this.master,
    required this.sourceTeaching,
    required this.original,
    required this.motivationalContent,
  });

  factory DailyQuote.fromJson(Map<String, dynamic> json) => DailyQuote(
        id: (json['id'] as num).toInt(),
        master: json['master'] as String,
        sourceTeaching: json['source_teaching'] as String,
        original: json['original'] as String,
        motivationalContent: json['motivational_content'] as String,
      );
}

/// Provides the two daily quotes from the Discipline & Early Rising collection.
///
/// Quotes are picked two at a time, sequentially, cycling through all 21
/// entries. The pair resets from quote 1 after all have been used.
class QuoteService {
  static List<DailyQuote>? _quotes;

  static Future<List<DailyQuote>> _load() async {
    if (_quotes != null) return _quotes!;
    final raw = await rootBundle
        .loadString('assets/data/discipline_morning_quotes.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _quotes = (data['quotes'] as List)
        .map((e) => DailyQuote.fromJson(e as Map<String, dynamic>))
        .toList();
    return _quotes!;
  }

  /// Returns the two quotes for today, chosen by advancing 2 positions per
  /// calendar day from a fixed epoch (2025-01-01) and wrapping around.
  static Future<(DailyQuote, DailyQuote)> getTodayPair() async {
    final quotes = await _load();
    final n = quotes.length; // 21
    final days = DateTime.now()
        .difference(DateTime(2025, 1, 1))
        .inDays
        .abs(); // abs: guard against clock oddities
    final startIndex = (days * 2) % n;
    return (quotes[startIndex], quotes[(startIndex + 1) % n]);
  }

  /// Builds the full writing-challenge prompt text for today.
  ///
  /// Includes all four fields of both quotes and always ends with the
  /// closing affirmation.
  static Future<String> buildWritingPrompt() async {
    final (q1, q2) = await getTodayPair();
    return _format(q1, q2);
  }

  /// Returns the text the user must actually type in the Writing Challenge:
  /// only the motivational_content of both quotes + closing affirmation.
  /// Master, source_teaching, and original are shown for reference only.
  static String buildTypingTarget(DailyQuote q1, DailyQuote q2) {
    final buf = StringBuffer();
    buf.writeln(q1.motivationalContent);
    buf.writeln();
    buf.writeln(q2.motivationalContent);
    buf.writeln();
    buf.write('Discipline is the bedrock of Success.');
    return buf.toString();
  }

  /// Public helper so callers can build the prompt from a pair they already hold.
  static String buildPromptFromPair(DailyQuote q1, DailyQuote q2) =>
      _format(q1, q2);

  static String _format(DailyQuote q1, DailyQuote q2) {
    final buf = StringBuffer();

    // Quote 1
    buf.writeln('${q1.master} (${q1.sourceTeaching})');
    buf.writeln('"${q1.original}"');
    buf.writeln(q1.motivationalContent);

    buf.writeln();

    // Quote 2
    buf.writeln('${q2.master} (${q2.sourceTeaching})');
    buf.writeln('"${q2.original}"');
    buf.writeln(q2.motivationalContent);

    buf.writeln();

    // Closing affirmation — always present
    buf.write('Discipline is the bedrock of Success.');

    return buf.toString();
  }

  /// Pre-loads quotes into memory so the ringing screen doesn't stutter.
  static Future<void> preload() => _load();
}
