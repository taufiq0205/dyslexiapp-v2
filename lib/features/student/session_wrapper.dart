import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';
import 'exercises/read_aloud_screen.dart';
import 'exercises/word_match_screen.dart';
import 'exercises/sentence_build_screen.dart';
import 'exercises/spell_check_screen.dart';
import 'session_complete_screen.dart';

class SessionWrapper extends StatefulWidget {
  final String assignmentId;
  final String activityType;
  final List<Map<String, dynamic>> words;

  const SessionWrapper({
    super.key,
    required this.assignmentId,
    required this.activityType,
    required this.words,
  });

  @override
  State<SessionWrapper> createState() => _SessionWrapperState();
}

class _SessionWrapperState extends State<SessionWrapper> {
  String? _sessionId;

  @override
  void initState() {
    super.initState();
    _startSession();
  }

  Future<void> _startSession() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    final res = await SupabaseService.client
        .from('sessions')
        .insert({'student_id': uid, 'assignment_id': widget.assignmentId})
        .select('id')
        .single();
    if (mounted) setState(() => _sessionId = res['id'] as String);
  }

  Future<void> _completeSession(List<bool> results) async {
    final sid = _sessionId;
    if (sid == null) return;

    final score = results.isEmpty
        ? 0
        : ((results.where((r) => r).length / results.length) * 100).round();

    await SupabaseService.client.from('sessions').update({
      'completed_at': DateTime.now().toIso8601String(),
      'score_percent': score,
    }).eq('id', sid);

    for (var i = 0; i < results.length && i < widget.words.length; i++) {
      await SupabaseService.client.from('session_responses').insert({
        'session_id': sid,
        'word_id': widget.words[i]['id'],
        'correct': results[i],
      });
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SessionCompleteScreen(scorePercent: score)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sessionId == null || widget.words.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    switch (widget.activityType) {
      case 'read_aloud':
        return ReadAloudScreen(words: widget.words, onComplete: _completeSession);
      case 'word_match':
        return WordMatchScreen(words: widget.words, onComplete: _completeSession);
      case 'sentence_build':
        return SentenceBuildScreen(words: widget.words, onComplete: _completeSession);
      case 'spell_check':
        return SpellCheckScreen(words: widget.words, onComplete: _completeSession);
      default:
        return Scaffold(
          body: Center(child: Text('Unknown activity: ${widget.activityType}')),
        );
    }
  }
}
