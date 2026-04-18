import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/ai_service.dart';

class SessionCompleteScreen extends StatefulWidget {
  final int scorePercent;

  const SessionCompleteScreen({super.key, required this.scorePercent});

  @override
  State<SessionCompleteScreen> createState() => _SessionCompleteScreenState();
}

class _SessionCompleteScreenState extends State<SessionCompleteScreen> {
  final _ai = AiService();
  String _message = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMessage();
  }

  Future<void> _loadMessage() async {
    final msg = await _ai.encouragement(widget.scorePercent);
    if (mounted) setState(() { _message = msg; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final score = widget.scorePercent;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(score >= 80 ? '⭐' : score >= 50 ? '👍' : '💪', style: const TextStyle(fontSize: 80)),
                const SizedBox(height: 16),
                Text('$score%', style: Theme.of(context).textTheme.displayLarge),
                const SizedBox(height: 16),
                if (_loading)
                  const CircularProgressIndicator()
                else
                  Text(_message, style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () => context.go('/student/home'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size(200, 56)),
                  child: const Text('Back to Activities'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
