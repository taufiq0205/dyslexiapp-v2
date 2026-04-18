import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class WordMatchScreen extends StatefulWidget {
  final List<Map<String, dynamic>> words;
  final void Function(List<bool> results) onComplete;

  const WordMatchScreen({super.key, required this.words, required this.onComplete});

  @override
  State<WordMatchScreen> createState() => _WordMatchScreenState();
}

class _WordMatchScreenState extends State<WordMatchScreen> {
  final _tts = FlutterTts();
  int _index = 0;
  final List<bool> _results = [];
  String? _selected;
  bool _answered = false;
  late List<String> _choices;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('en-US');
    _tts.setSpeechRate(0.4);
    _buildChoices();
    _playWord();
  }

  void _buildChoices() {
    final correct = widget.words[_index]['word'] as String;
    final others = widget.words
        .map((w) => w['word'] as String)
        .where((w) => w != correct)
        .toList()
      ..shuffle();
    final choices = ([correct, ...others.take(3)])..shuffle();
    _choices = choices;
  }

  Future<void> _playWord() async {
    await _tts.speak(widget.words[_index]['word'] as String);
  }

  void _select(String word) {
    if (_answered) return;
    final correct = widget.words[_index]['word'] as String;
    setState(() { _selected = word; _answered = true; });
    _results.add(word == correct);
  }

  void _next() {
    if (_index < widget.words.length - 1) {
      setState(() { _index++; _selected = null; _answered = false; });
      _buildChoices();
      _playWord();
    } else {
      widget.onComplete(_results);
    }
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final correct = widget.words[_index]['word'] as String;
    return Scaffold(
      appBar: AppBar(title: Text('${_index + 1} / ${widget.words.length}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Text('Which word did you hear?', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            IconButton.filled(iconSize: 40, onPressed: _playWord, icon: const Icon(Icons.volume_up)),
            const SizedBox(height: 32),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                children: _choices.map((word) {
                  Color? bg;
                  if (_answered && word == _selected) {
                    bg = word == correct ? Colors.green.shade200 : Colors.red.shade200;
                  } else if (_answered && word == correct) {
                    bg = Colors.green.shade100;
                  }
                  return GestureDetector(
                    onTap: () => _select(word),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg ?? Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Theme.of(context).colorScheme.outline),
                      ),
                      alignment: Alignment.center,
                      child: Text(word, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_answered)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ElevatedButton.icon(
                  onPressed: _next,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(_index < widget.words.length - 1 ? 'Next' : 'Finish'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size(200, 56)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
