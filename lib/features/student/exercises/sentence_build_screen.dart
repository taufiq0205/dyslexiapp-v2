import 'package:flutter/material.dart';

class SentenceBuildScreen extends StatefulWidget {
  final List<Map<String, dynamic>> words;
  final void Function(List<bool> results) onComplete;

  const SentenceBuildScreen({super.key, required this.words, required this.onComplete});

  @override
  State<SentenceBuildScreen> createState() => _SentenceBuildScreenState();
}

class _SentenceBuildScreenState extends State<SentenceBuildScreen> {
  int _index = 0;
  final List<bool> _results = [];
  late List<String> _shuffled;
  List<String> _arranged = [];
  bool _checked = false;
  bool? _correct;

  @override
  void initState() {
    super.initState();
    _buildSentence();
  }

  void _buildSentence() {
    final word = widget.words[_index]['word'] as String;
    final syllables = (widget.words[_index]['syllables'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [word];
    _shuffled = List<String>.from(syllables)..shuffle();
    _arranged = [];
    _checked = false;
    _correct = null;
  }

  void _tap(String part, {required bool fromShuffled}) {
    if (_checked) return;
    setState(() {
      if (fromShuffled) {
        _shuffled.remove(part);
        _arranged.add(part);
      } else {
        _arranged.remove(part);
        _shuffled.add(part);
      }
    });
  }

  void _check() {
    final word = widget.words[_index]['word'] as String;
    final answer = _arranged.join('').toLowerCase();
    final isCorrect = answer == word.toLowerCase();
    setState(() { _checked = true; _correct = isCorrect; });
    _results.add(isCorrect);
  }

  void _next() {
    if (_index < widget.words.length - 1) {
      setState(() { _index++; });
      _buildSentence();
      setState(() {});
    } else {
      widget.onComplete(_results);
    }
  }

  Widget _tile(String part, {required bool fromShuffled}) => GestureDetector(
        onTap: () => _tap(part, fromShuffled: fromShuffled),
        child: Container(
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(part, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${_index + 1} / ${widget.words.length}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Build the word from its parts:', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            Text('Your answer:', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _checked == false
                      ? Theme.of(context).colorScheme.outline
                      : (_correct == true ? Colors.green : Colors.red),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Wrap(
                children: _arranged.map((p) => _tile(p, fromShuffled: false)).toList(),
              ),
            ),
            const SizedBox(height: 24),
            Text('Available parts:', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Wrap(children: _shuffled.map((p) => _tile(p, fromShuffled: true)).toList()),
            if (_checked && _correct == false) ...[
              const SizedBox(height: 16),
              Text(
                'The word is: ${widget.words[_index]['word']}',
                style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 18),
              ),
            ],
            const Spacer(),
            Row(
              children: [
                if (!_checked)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _arranged.isEmpty ? null : _check,
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
                      child: const Text('Check'),
                    ),
                  )
                else
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _next,
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(_index < widget.words.length - 1 ? 'Next' : 'Finish'),
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

