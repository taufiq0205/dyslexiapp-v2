import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';
import '../parent/progress_chart.dart';

class ReportingScreen extends StatefulWidget {
  const ReportingScreen({super.key});

  @override
  State<ReportingScreen> createState() => _ReportingScreenState();
}

class _ReportingScreenState extends State<ReportingScreen> {
  List<Map<String, dynamic>> _students = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;

    final classData = await SupabaseService.client
        .from('classes')
        .select('id, name, class_students(student_id, profiles(id, full_name))')
        .eq('teacher_id', uid);

    final students = <Map<String, dynamic>>[];
    for (final cls in List<Map<String, dynamic>>.from(classData)) {
      for (final cs in (cls['class_students'] as List? ?? [])) {
        final profile = cs['profiles'];
        if (profile != null) {
          students.add({
            'id': profile['id'],
            'name': profile['full_name'],
            'class': cls['name'],
          });
        }
      }
    }

    if (mounted) setState(() { _students = students; _loading = false; });
  }

  void _openDetail(Map<String, dynamic> student) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _StudentDetailScreen(student: student)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_students.isEmpty) return const Center(child: Text('No students in your classes yet.'));
    return ListView.builder(
      itemCount: _students.length,
      itemBuilder: (_, i) {
        final s = _students[i];
        return ListTile(
          title: Text(s['name'] as String),
          subtitle: Text(s['class'] as String),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openDetail(s),
        );
      },
    );
  }
}

class _StudentDetailScreen extends StatefulWidget {
  final Map<String, dynamic> student;
  const _StudentDetailScreen({required this.student});

  @override
  State<_StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<_StudentDetailScreen> {
  List<Map<String, dynamic>> _sessions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await SupabaseService.client
        .from('sessions')
        .select('*, assignments(activity_type)')
        .eq('student_id', widget.student['id'] as String)
        .order('started_at', ascending: false);
    if (mounted) setState(() { _sessions = List<Map<String, dynamic>>.from(data); _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.student['name'] as String;
    final completed = _sessions.where((s) => s['completed_at'] != null).toList();
    final avg = completed.isEmpty
        ? 0
        : (completed.map((s) => (s['score_percent'] as int?) ?? 0).reduce((a, b) => a + b) / completed.length).round();

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Avg Accuracy: $avg%', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                ProgressChart(sessions: _sessions),
                const SizedBox(height: 16),
                const Divider(),
                ...completed.map((s) => ListTile(
                      title: Text(s['assignments']?['activity_type'] ?? 'Session'),
                      subtitle: Text(s['started_at']?.toString().substring(0, 10) ?? ''),
                      trailing: Text('${s['score_percent'] ?? '—'}%'),
                    )),
              ],
            ),
    );
  }
}
