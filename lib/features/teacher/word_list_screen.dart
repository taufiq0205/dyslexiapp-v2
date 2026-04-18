import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';
import '../../core/services/ai_service.dart';

class WordListScreen extends StatefulWidget {
  const WordListScreen({super.key});

  @override
  State<WordListScreen> createState() => _WordListScreenState();
}

class _WordListScreenState extends State<WordListScreen> {
  final _ai = AiService();
  List<Map<String, dynamic>> _lists = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    final data = await SupabaseService.client
        .from('word_lists')
        .select('*, words(*)')
        .eq('teacher_id', uid)
        .order('created_at');
    if (mounted) setState(() { _lists = List<Map<String, dynamic>>.from(data); _loading = false; });
  }

  Future<void> _createList() async {
    final nameCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('New Word List'),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'List name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
        ],
      ),
    );
    if (confirmed != true || nameCtrl.text.trim().isEmpty) return;
    final uid = SupabaseService.currentUser!.id;
    await SupabaseService.client.from('word_lists').insert({'teacher_id': uid, 'name': nameCtrl.text.trim()});
    _loadLists();
  }

  Future<void> _addWord(String listId) async {
    final wordCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Word'),
        content: TextField(controller: wordCtrl, decoration: const InputDecoration(labelText: 'Word')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );
    if (confirmed != true || wordCtrl.text.trim().isEmpty) return;
    final word = wordCtrl.text.trim();
    final syllables = await _ai.syllableBreakdown(word);
    await SupabaseService.client.from('words').insert({
      'word_list_id': listId,
      'word': word,
      'syllables': syllables,
    });
    _loadLists();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      body: _lists.isEmpty
          ? const Center(child: Text('No word lists yet. Tap + to create one.'))
          : ListView.builder(
              itemCount: _lists.length,
              itemBuilder: (_, i) {
                final list = _lists[i];
                final words = (list['words'] as List?) ?? [];
                return ExpansionTile(
                  title: Text(list['name'] as String),
                  subtitle: Text('${words.length} words'),
                  children: [
                    ...words.map((w) => ListTile(
                          title: Text(w['word'] as String),
                          subtitle: Text((w['syllables'] as List).join(' · ')),
                        )),
                    ListTile(
                      leading: const Icon(Icons.add),
                      title: const Text('Add word'),
                      onTap: () => _addWord(list['id'] as String),
                    ),
                  ],
                );
              },
            ),
      floatingActionButton: FloatingActionButton(onPressed: _createList, child: const Icon(Icons.add)),
    );
  }
}
