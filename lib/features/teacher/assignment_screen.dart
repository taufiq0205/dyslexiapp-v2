import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';

class AssignmentScreen extends StatefulWidget {
  const AssignmentScreen({super.key});

  @override
  State<AssignmentScreen> createState() => _AssignmentScreenState();
}

class _AssignmentScreenState extends State<AssignmentScreen> {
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
    final data = await SupabaseService.client
        .from('assignments')
        .select('*, word_lists(name), classes(name)')
        .order('created_at', ascending: false);
    if (mounted) setState(() { _assignments = List<Map<String, dynamic>>.from(data); _loading = false; });
  }

  Future<void> _createAssignment() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;

    final classesData = await SupabaseService.client.from('classes').select().eq('teacher_id', uid);
    final listsData = await SupabaseService.client.from('word_lists').select().eq('teacher_id', uid);

    if (!mounted) return;

    final classes = List<Map<String, dynamic>>.from(classesData);
    final lists = List<Map<String, dynamic>>.from(listsData);

    if (classes.isEmpty || lists.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a class and word list first')),
      );
      return;
    }

    String? selectedClass = classes.first['id'] as String;
    String? selectedList = lists.first['id'] as String;
    String selectedActivity = 'read_aloud';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('New Assignment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedClass,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: classes.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['name'] as String))).toList(),
                  onChanged: (v) => setS(() => selectedClass = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedList,
                  decoration: const InputDecoration(labelText: 'Word List'),
                  items: lists.map((l) => DropdownMenuItem(value: l['id'] as String, child: Text(l['name'] as String))).toList(),
                  onChanged: (v) => setS(() => selectedList = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedActivity,
                  decoration: const InputDecoration(labelText: 'Activity'),
                  items: const [
                    DropdownMenuItem(value: 'read_aloud', child: Text('Read Aloud')),
                    DropdownMenuItem(value: 'spell_check', child: Text('Spell Check')),
                    DropdownMenuItem(value: 'word_match', child: Text('Word Matching')),
                    DropdownMenuItem(value: 'sentence_build', child: Text('Sentence Building')),
                  ],
                  onChanged: (v) => setS(() => selectedActivity = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await SupabaseService.client.from('assignments').insert({
                  'class_id': selectedClass,
                  'word_list_id': selectedList,
                  'activity_type': selectedActivity,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                _loadAssignments();
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      body: _assignments.isEmpty
          ? const Center(child: Text('No assignments yet.'))
          : ListView.builder(
              itemCount: _assignments.length,
              itemBuilder: (_, i) {
                final a = _assignments[i];
                return ListTile(
                  title: Text(a['activity_type'] as String),
                  subtitle: Text('${a['classes']?['name']} · ${a['word_lists']?['name']}'),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(onPressed: _createAssignment, child: const Icon(Icons.add)),
    );
  }
}
