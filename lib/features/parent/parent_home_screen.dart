import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/supabase_service.dart';
import 'progress_chart.dart';

class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({super.key});

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  Map<String, dynamic>? _child;
  List<Map<String, dynamic>> _sessions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;

    final link = await SupabaseService.client
        .from('parent_children')
        .select('student_id, profiles!parent_children_student_id_fkey(full_name)')
        .eq('parent_id', uid)
        .maybeSingle();

    if (link == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final studentId = link['student_id'] as String;
    final sessions = await SupabaseService.client
        .from('sessions')
        .select('*, assignments(activity_type)')
        .eq('student_id', studentId)
        .order('started_at', ascending: false)
        .limit(50);

    if (mounted) {
      setState(() {
        _child = link['profiles'] as Map<String, dynamic>?;
        _sessions = List<Map<String, dynamic>>.from(sessions);
        _loading = false;
      });
    }
  }

  Future<void> _signOut() async {
    await SupabaseService.client.auth.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final completed = _sessions.where((s) => s['completed_at'] != null).toList();
    final avg = completed.isEmpty
        ? 0
        : (completed.map((s) => (s['score_percent'] as int?) ?? 0).reduce((a, b) => a + b) / completed.length).round();

    final streak = _computeStreak(completed);

    return Scaffold(
      appBar: AppBar(
        title: Text(_child?['full_name'] ?? "My Child's Progress"),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _signOut),
        ],
      ),
      body: _child == null
          ? const Center(child: Text("No child linked yet.\nContact your child's teacher.", textAlign: TextAlign.center))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatCard(label: 'Sessions', value: '${completed.length}'),
                    _StatCard(label: 'Avg Accuracy', value: '$avg%'),
                    _StatCard(label: 'Day Streak', value: '$streak 🔥'),
                  ],
                ),
                const SizedBox(height: 24),
                Text('7-Day Progress', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ProgressChart(sessions: completed),
                const SizedBox(height: 24),
                Text('Recent Sessions', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...completed.take(10).map((s) => ListTile(
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(s['assignments']?['activity_type'] ?? 'Session'),
                      subtitle: Text(s['started_at']?.toString().substring(0, 10) ?? ''),
                      trailing: Text('${s['score_percent'] ?? '—'}%',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    )),
              ],
            ),
    );
  }

  int _computeStreak(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) return 0;
    final days = sessions
        .where((s) => s['completed_at'] != null)
        .map((s) => DateTime.parse(s['completed_at'] as String))
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    int streak = 0;
    var expected = DateTime.now();
    expected = DateTime(expected.year, expected.month, expected.day);
    for (final d in days) {
      if (d == expected || d == expected.subtract(const Duration(days: 1))) {
        streak++;
        expected = d.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineMedium),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
