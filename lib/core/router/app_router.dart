import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:to_do_app/features/todo/presentation/screens/home_screen.dart';
import 'package:to_do_app/features/todo/presentation/screens/settings_screen.dart';
import 'package:to_do_app/features/todo/presentation/screens/task_detail_screen.dart';
import 'package:to_do_app/features/todo/presentation/screens/task_form_screen.dart';

/// Cấu hình điều hướng khai báo bằng `go_router` hỗ trợ deep-link trên Web, Android và iOS.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/task/new',
        name: 'task_new',
        builder: (context, state) => const TaskFormScreen(),
      ),
      GoRoute(
        path: '/task/:id',
        name: 'task_detail',
        builder: (context, state) {
          final taskId = state.pathParameters['id']!;
          return TaskDetailScreen(taskId: taskId);
        },
      ),
      GoRoute(
        path: '/task/:id/edit',
        name: 'task_edit',
        builder: (context, state) {
          final taskId = state.pathParameters['id']!;
          return TaskFormScreen(taskId: taskId);
        },
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
