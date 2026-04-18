import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/supabase_service.dart';
import 'classes_screen.dart';
import 'word_list_screen.dart';
import 'assignment_screen.dart';
import 'reporting_screen.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _tab = 0;

  final _tabs = const [
    ClassesScreen(),
    WordListScreen(),
    AssignmentScreen(),
    ReportingScreen(),
  ];

  Future<void> _signOut() async {
    await SupabaseService.client.auth.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.settings), onPressed: () => context.go('/settings')),
          IconButton(icon: const Icon(Icons.logout), onPressed: _signOut),
        ],
      ),
      body: _tabs[_tab],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Classes'),
          BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Word Lists'),
          BottomNavigationBarItem(icon: Icon(Icons.assignment), label: 'Assignments'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Reports'),
        ],
      ),
    );
  }
}
