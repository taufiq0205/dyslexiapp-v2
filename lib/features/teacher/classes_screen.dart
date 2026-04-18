import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  List<Map<String, dynamic>> _classes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    final data = await SupabaseService.client
        .from('classes')
        .select()
        .eq('teacher_id', uid)
        .order('created_at');
    if (mounted) setState(() { _classes = List<Map<String, dynamic>>.from(data); _loading = false; });
  }

  Future<void> _createClass() async {
    final nameCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('New Class'),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Class name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
        ],
      ),
    );
    if (confirmed != true || nameCtrl.text.trim().isEmpty) return;
    final uid = SupabaseService.currentUser!.id;
    await SupabaseService.client.from('classes').insert({'teacher_id': uid, 'name': nameCtrl.text.trim()});
    _loadClasses();
  }

  Future<void> _deleteClass(String id) async {
    await SupabaseService.client.from('classes').delete().eq('id', id);
    _loadClasses();
  }

  Future<void> _inviteStudent(String classId) async {
    final emailCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Invite Student'),
        content: TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Student email')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Invite')),
        ],
      ),
    );
    if (confirmed != true || emailCtrl.text.trim().isEmpty) return;
    final data = await SupabaseService.client
        .from('profiles')
        .select('id')
        .eq('role', 'student')
        .ilike('full_name', emailCtrl.text.trim())
        .maybeSingle();
    if (data == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student not found')));
      return;
    }
    await SupabaseService.client.from('class_students').upsert({'class_id': classId, 'student_id': data['id']});
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student added!')));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      body: _classes.isEmpty
          ? const Center(child: Text('No classes yet. Tap + to create one.'))
          : ListView.builder(
              itemCount: _classes.length,
              itemBuilder: (_, i) {
                final cls = _classes[i];
                return ListTile(
                  title: Text(cls['name'] as String),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.person_add), onPressed: () => _inviteStudent(cls['id'] as String)),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _deleteClass(cls['id'] as String)),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createClass,
        child: const Icon(Icons.add),
      ),
    );
  }
}
