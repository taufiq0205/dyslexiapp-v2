import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/teacher/teacher_home_screen.dart';
import '../../features/student/student_home_screen.dart';
import '../../features/parent/parent_home_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../services/supabase_service.dart';
import '../models/profile.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) async {
      final user = SupabaseService.currentUser;
      final isAuthRoute =
          state.matchedLocation == '/login' || state.matchedLocation == '/signup';

      if (user == null) {
        return isAuthRoute ? null : '/login';
      }

      if (isAuthRoute) {
        final data = await SupabaseService.client
            .from('profiles')
            .select('role')
            .eq('id', user.id)
            .maybeSingle();
        if (data == null) return '/signup';
        final role = UserRole.values.firstWhere((r) => r.name == data['role']);
        return _homeForRole(role);
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
      GoRoute(path: '/teacher/home', builder: (context, state) => const TeacherHomeScreen()),
      GoRoute(path: '/student/home', builder: (context, state) => const StudentHomeScreen()),
      GoRoute(path: '/parent/home', builder: (context, state) => const ParentHomeScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.error}')),
    ),
  );
});

String _homeForRole(UserRole role) {
  switch (role) {
    case UserRole.teacher:
      return '/teacher/home';
    case UserRole.student:
      return '/student/home';
    case UserRole.parent:
      return '/parent/home';
  }
}
