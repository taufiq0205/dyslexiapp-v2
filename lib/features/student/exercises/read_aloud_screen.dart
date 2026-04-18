import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class ReadAloudScreen extends StatefulWidget {
  final List<Map<String, dynamic>> words;
  final void Function(List<bool> results) onComplete;

  const ReadAloudScreen({super.key, required this.words, required this.onComplete});

  @override
  State<ReadAloudScreen> createState() => _ReadAloudScreenState();
}

class _ReadAloudScreenState extends State<ReadAloudScreen> {
  final _tts = FlutterTts();
  int _wordIndex = 0;
  int _highlightedSyllable = -1;
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.4);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() { _speaking = false; _highlightedSyllable = -1; });
    });
    _speak();
  }

  List<String> get _currentSyllables {
    final raw = widget.words[_wordIndex]['syllables'];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return [widget.words[_wordIndex]['word'] as String];
  }

  String get _currentWord => widget.words[_wordIndex]['word'] as String;

  Future<void> _speak() async {
    setState(() { _speaking = true; _highlightedSyllable = -1; });
    final syllables = _currentSyllables;
    final msPerSyllable = (1200 / syllables.length).round();

    await _tts.speak(_currentWord);
    for (var i = 0; i < syllables.length; i++) {
      if (!mounted) return;
      setState(() => _highlightedSyllable = i);
      await Future.delayed(Duration(milliseconds: msPerSyllable));
    }
  }

  void _next() {
    _tts.stop();
    if (_wordIndex < widget.words.length - 1) {
      setState(() { _wordIndex++; _highlightedSyllable = -1; });
      _speak();
    } else {
      widget.onComplete(List.filled(widget.words.length, true));
    }
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final syllables = _currentSyllables;
    return Scaffold(
      appBar: AppBar(title: Text('${_wordIndex + 1} / ${widget.words.length}')),
      body: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              children: List.generate(syllables.length, (i) {
                final highlighted = i == _highlightedSyllable;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: highlighted
                        ? Theme.of(context).colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    syllables[i],
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: highlighted
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 48),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filled(
                  iconSize: 48,
                  onPressed: _speaking ? null : _speak,
                  icon: const Icon(Icons.volume_up),
                ),
                const SizedBox(width: 24),
                ElevatedButton.icon(
                  onPressed: _next,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(_wordIndex < widget.words.length - 1 ? 'Next' : 'Finish'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size(140, 56)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
