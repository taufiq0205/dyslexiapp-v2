import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/services/ai_service.dart';

class SpellCheckScreen extends StatefulWidget {
  final List<Map<String, dynamic>> words;
  final void Function(List<bool> results) onComplete;

  const SpellCheckScreen({super.key, required this.words, required this.onComplete});

  @override
  State<SpellCheckScreen> createState() => _SpellCheckScreenState();
}

class _SpellCheckScreenState extends State<SpellCheckScreen> {
  final _stt = SpeechToText();
  final _ai = AiService();
  int _index = 0;
  final List<bool> _results = [];
  bool _listening = false;
  bool _evaluating = false;
  bool? _correct;
  String _hint = '';
  String _heard = '';
  bool _sttAvailable = false;

  @override
  void initState() {
    super.initState();
    _initStt();
  }

  Future<void> _initStt() async {
    _sttAvailable = await _stt.initialize();
    setState(() {});
  }

  Future<void> _listen() async {
    if (!_sttAvailable) {
      setState(() { _hint = 'Microphone not available'; });
      return;
    }
    setState(() { _listening = true; _correct = null; _hint = ''; _heard = ''; });
    await _stt.listen(
      onResult: (result) {
        if (result.finalResult) {
          setState(() { _heard = result.recognizedWords; _listening = false; });
          _evaluate(result.recognizedWords);
        }
      },
      listenFor: const Duration(seconds: 6),
      pauseFor: const Duration(seconds: 2),
    );
  }

  Future<void> _evaluate(String heard) async {
    final target = widget.words[_index]['word'] as String;
    setState(() => _evaluating = true);
    final result = await _ai.evaluatePronunciation(target, heard);
    _results.add(result.correct);
    if (mounted) {
      setState(() {
        _correct = result.correct;
        _hint = result.correct ? '' : result.hint;
        _evaluating = false;
      });
    }
  }

  void _next() {
    if (_index < widget.words.length - 1) {
      setState(() { _index++; _correct = null; _hint = ''; _heard = ''; });
    } else {
      widget.onComplete(_results);
    }
  }

  @override
  void dispose() {
    _stt.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.words[_index]['word'] as String;
    return Scaffold(
      appBar: AppBar(title: Text('${_index + 1} / ${widget.words.length}')),
      body: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(word, style: const TextStyle(fontSize: 56, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Say this word out loud!', style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 40),
            if (_heard.isNotEmpty)
              Text('I heard: "$_heard"', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (_evaluating)
              const CircularProgressIndicator()
            else if (_correct == true)
              Column(children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 64),
                const SizedBox(height: 8),
                const Text('Great job!', style: TextStyle(fontSize: 22, color: Colors.green)),
              ])
            else if (_correct == false)
              Column(children: [
                const Icon(Icons.cancel, color: Colors.red, size: 64),
                const SizedBox(height: 8),
                Text(_hint, style: const TextStyle(fontSize: 18), textAlign: TextAlign.center),
              ]),
            const SizedBox(height: 40),
            if (_correct == null && !_evaluating)
              ElevatedButton.icon(
                onPressed: _listening ? null : _listen,
                icon: Icon(_listening ? Icons.mic : Icons.mic_none),
                label: Text(_listening ? 'Listening...' : 'Tap to speak'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(200, 64)),
              )
            else if (_correct != null)
              ElevatedButton.icon(
                onPressed: _next,
                icon: const Icon(Icons.arrow_forward),
                label: Text(_index < widget.words.length - 1 ? 'Next' : 'Finish'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(200, 56)),
              ),
          ],
        ),
      ),
    );
  }
}
