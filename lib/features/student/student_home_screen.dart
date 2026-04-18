import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/supabase_service.dart';
import 'session_wrapper.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  List<Map<String, dynamic>> _assignments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;

    final classIds = await SupabaseService.client
        .from('class_students')
        .select('class_id')
        .eq('student_id', uid);

    if (classIds.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final ids = (classIds as List).map((e) => e['class_id'] as String).toList();

    final data = await SupabaseService.client
        .from('assignments')
        .select('*, word_lists(name, words(*))')
        .filter('class_id', 'in', '(${ids.map((id) => '"$id"').join(',')})')
        .order('created_at', ascending: false);

    if (mounted) {
      setState(() {
        _assignments = List<Map<String, dynamic>>.from(data);
        _loading = false;
      });
    }
  }

  Future<void> _startActivity(Map<String, dynamic> assignment) async {
    final wordList = assignment['word_lists'] as Map<String, dynamic>?;
    final words = (wordList?['words'] as List? ?? [])
        .map((w) => Map<String, dynamic>.from(w as Map))
        .toList();

    if (words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This activity has no words yet')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SessionWrapper(
          assignmentId: assignment['id'] as String,
          activityType: assignment['activity_type'] as String,
          words: words,
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    await SupabaseService.client.auth.signOut();
    if (mounted) context.go('/login');
  }

  String _activityLabel(String type) {
    switch (type) {
      case 'read_aloud': return 'Read Aloud';
      case 'word_match': return 'Word Matching';
      case 'sentence_build': return 'Sentence Building';
      case 'spell_check': return 'Spell Check';
      default: return type;
    }
  }

  IconData _activityIcon(String type) {
    switch (type) {
      case 'read_aloud': return Icons.volume_up;
      case 'word_match': return Icons.image_search;
      case 'sentence_build': return Icons.reorder;
      case 'spell_check': return Icons.mic;
      default: return Icons.school;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Activities'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _signOut),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _assignments.isEmpty
              ? const Center(child: Text('No activities assigned yet.\nAsk your teacher!', textAlign: TextAlign.center))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _assignments.length,
                  itemBuilder: (_, i) {
                    final a = _assignments[i];
                    final type = a['activity_type'] as String;
                    final listName = a['word_lists']?['name'] ?? 'Unknown';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        leading: Icon(_activityIcon(type), size: 36),
                        title: Text(_activityLabel(type), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        subtitle: Text(listName as String),
                        trailing: ElevatedButton(
                          onPressed: () => _startActivity(a),
                          child: const Text('Start'),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
