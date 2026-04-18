import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AiService {
  static const _hostKey = 'lm_studio_host';
  static const _defaultHost = '192.168.1.100';
  static const _port = 1234;

  Future<String> _host() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_hostKey) ?? _defaultHost;
  }

  String _baseUrl(String host) => 'http://$host:$_port/v1';

  Future<Map<String, dynamic>?> _chat(
    String host,
    String prompt, {
    int timeoutSeconds = 10,
  }) async {
    final uri = Uri.parse('${_baseUrl(host)}/chat/completions');
    final body = jsonEncode({
      'model': 'gemma',
      'messages': [
        {'role': 'user', 'content': prompt}
      ],
      'temperature': 0.3,
    });
    final res = await http
        .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(Duration(seconds: timeoutSeconds));
    if (res.statusCode != 200) return null;
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return decoded;
  }

  String? _extractContent(Map<String, dynamic>? response) {
    try {
      return response?['choices']?[0]?['message']?['content'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> syllableBreakdown(String word) async {
    try {
      final host = await _host();
      final result = await _chat(
        host,
        'Break the word "$word" into syllables for a 6-year-old. '
        'Reply with ONLY a JSON array, e.g. ["but","ter","fly"]. No other text.',
        timeoutSeconds: 10,
      );
      final content = _extractContent(result);
      if (content == null) return [word];
      final start = content.indexOf('[');
      final end = content.lastIndexOf(']');
      if (start == -1 || end == -1) return [word];
      final syllables = (jsonDecode(content.substring(start, end + 1)) as List)
          .map((e) => e.toString())
          .toList();
      return syllables.isEmpty ? [word] : syllables;
    } catch (_) {
      return [word];
    }
  }

  Future<({bool correct, String hint})> evaluatePronunciation(
    String targetWord,
    String sttResult,
  ) async {
    try {
      final host = await _host();
      final result = await _chat(
        host,
        'The target word is "$targetWord". The child said "$sttResult". '
        'Did they say it correctly? Reply with ONLY JSON: '
        '{"correct": true/false, "hint": "short phonetic tip for a 5-year-old"}',
        timeoutSeconds: 5,
      );
      final content = _extractContent(result);
      if (content == null) return (correct: false, hint: 'Try again!');
      final start = content.indexOf('{');
      final end = content.lastIndexOf('}');
      if (start == -1 || end == -1) return (correct: false, hint: 'Try again!');
      final map = jsonDecode(content.substring(start, end + 1)) as Map<String, dynamic>;
      return (
        correct: map['correct'] as bool? ?? false,
        hint: map['hint'] as String? ?? 'Try again!',
      );
    } catch (_) {
      return (correct: false, hint: 'Try again!');
    }
  }

  Future<String> encouragement(int scorePercent) async {
    try {
      final host = await _host();
      final result = await _chat(
        host,
        'Generate a single encouraging sentence for a 6-year-old who just got '
        '$scorePercent% on a spelling exercise. Be warm and brief.',
        timeoutSeconds: 10,
      );
      return _extractContent(result) ?? _staticEncouragement(scorePercent);
    } catch (_) {
      return _staticEncouragement(scorePercent);
    }
  }

  String _staticEncouragement(int score) {
    if (score >= 80) return 'Amazing job! You are a star! ⭐';
    if (score >= 50) return 'Great effort! Keep practising!';
    return 'Good try! You can do it next time!';
  }

  Future<bool> healthCheck() async {
    try {
      final host = await _host();
      final uri = Uri.parse('${_baseUrl(host)}/models');
      final res = await http.get(uri).timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> setHost(String host) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_hostKey, host);
  }

  Future<String> getHost() async => _host();
}
