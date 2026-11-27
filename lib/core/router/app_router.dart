import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_shell.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/materials/materials_screen.dart';
import '../../features/members/members_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/schedule/schedule_screen.dart';
import '../../features/tasks/tasks_screen.dart';

GoRouter createAppRouter({
  required bool Function() isLoggedIn,
  required Listenable refreshListenable,
  List<NavigatorObserver> observers = const [],
}) {
  const publicPaths = {'/login', '/register', '/forgot-password'};

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refreshListenable,
    observers: observers,
    redirect: (context, state) {
      final loggedIn = isLoggedIn();
      final isPublicPath = publicPaths.contains(state.uri.path);

      if (!loggedIn && !isPublicPath) return '/login';
      if (loggedIn && isPublicPath) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(state: state, child: child),
        routes: [
          GoRoute(
            path: '/home',
            name: 'home',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'home',
              child: const HomeScreen(),
            ),
          ),
          GoRoute(
            path: '/schedule',
            name: 'schedule',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'schedule',
              child: const ScheduleScreen(),
            ),
          ),
          GoRoute(
            path: '/members',
            name: 'members',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'members',
              child: const MembersScreen(),
            ),
          ),
          GoRoute(
            path: '/tasks',
            name: 'tasks',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'tasks',
              child: const TasksScreen(),
            ),
          ),
          GoRoute(
            path: '/materials',
            name: 'materials',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'materials',
              child: const MaterialsScreen(),
            ),
          ),
          GoRoute(
            path: '/profile',
            name: 'profile',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'profile',
              child: const ProfileScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}
