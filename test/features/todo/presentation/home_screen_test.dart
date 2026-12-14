import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:to_do_app/core/router/app_router.dart';
import 'package:to_do_app/core/theme/app_theme.dart';
import 'package:to_do_app/data/models/todo_enums.dart';
import 'package:to_do_app/data/models/todo_task.dart';
import 'package:to_do_app/features/todo/providers/settings_providers.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

import '../providers/todo_providers_test.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

  Widget buildTestApp({
    required List<TodoTask> initialTasks,
  }) {
    final todoRepo = InMemoryTodoRepository(initialTasks);
    final settingsRepo = InMemorySettingsRepository();
    final notificationService = FakeNotificationService();

    return ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(todoRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final router = ref.watch(appRouterProvider);
          final settings = ref.watch(settingsProvider);
          return MaterialApp.router(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            locale: const Locale('vi', 'VN'),
            supportedLocales: const [Locale('vi', 'VN'), Locale('en', 'US')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: router,
          );
        },
      ),
    );
  }

  group('HomeScreen Widget Tests', () {
    testWidgets('hiển thị Empty State khi chưa có công việc nào',
        (tester) async {
      await tester.pumpWidget(buildTestApp(initialTasks: []));
      await tester.pumpAndSettle();

      expect(find.text('Chưa có công việc nào'), findsOneWidget);
      expect(find.text('0 / 0 đã hoàn thành'), findsOneWidget);
      expect(find.byKey(const Key('add_task_fab')), findsOneWidget);
    });

    testWidgets('hiển thị thống kê, danh sách task, checkbox và tìm kiếm',
        (tester) async {
      final now = DateTime.now();
      final tasks = [
        TodoTask(
          id: 't1',
          title: 'Hoàn thành UI Home',
          description: 'Sử dụng Material 3',
          dueDate: now.add(const Duration(hours: 3)),
          priority: TaskPriority.high,
          category: TaskCategory.work,
          isCompleted: false,
          createdAt: now,
        ),
        TodoTask(
          id: 't2',
          title: 'Đọc sách Flutter',
          dueDate: now.add(const Duration(hours: 6)),
          priority: TaskPriority.low,
          category: TaskCategory.study,
          isCompleted: true,
          createdAt: now,
        ),
      ];

      await tester.pumpWidget(buildTestApp(initialTasks: tasks));
      await tester.pumpAndSettle();

      // Kiểm tra thống kê ban đầu: 1 / 2 (50%)
      expect(find.text('1 / 2 đã hoàn thành'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Hoàn thành UI Home'), findsOneWidget);
      expect(find.text('Đọc sách Flutter'), findsOneWidget);

      // Tick checkbox của t1 -> tiến độ lên 2 / 2 (100%)
      await tester.tap(find.byKey(const Key('checkbox_t1')));
      await tester.pumpAndSettle();

      expect(find.text('2 / 2 đã hoàn thành'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      // Tìm kiếm theo tiêu đề
      await tester.enterText(
        find.byKey(const Key('search_task_field')),
        'Flutter',
      );
      await tester.pumpAndSettle();

      expect(find.text('Đọc sách Flutter'), findsOneWidget);
      expect(find.text('Hoàn thành UI Home'), findsNothing);
    });

    testWidgets('vuốt sang trái để xóa và bấm Hoàn tác trên SnackBar',
        (tester) async {
      final now = DateTime.now();
      final task = TodoTask(
        id: 't_swipe',
        title: 'Công việc cần vuốt xóa',
        dueDate: now.add(const Duration(hours: 2)),
        priority: TaskPriority.medium,
        category: TaskCategory.personal,
        isCompleted: false,
        createdAt: now,
      );

      await tester.pumpWidget(buildTestApp(initialTasks: [task]));
      await tester.pumpAndSettle();

      expect(find.text('Công việc cần vuốt xóa'), findsOneWidget);

      // Vuốt sang trái để xóa
      await tester.drag(
        find.byKey(const ValueKey('dismiss_t_swipe')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Công việc cần vuốt xóa'), findsNothing);
      expect(find.text('Hoàn tác'), findsOneWidget);

      // Nhấn Hoàn tác
      await tester.tap(find.text('Hoàn tác'));
      await tester.pumpAndSettle();

      expect(find.text('Công việc cần vuốt xóa'), findsOneWidget);
    });

    testWidgets('hiển thị giao diện 2 cột trên màn hình rộng (tablet/web)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final task = TodoTask(
        id: 't_wide',
        title: 'Công việc màn hình rộng',
        description: 'Chi tiết hiển thị ở cột phải',
        dueDate: now.add(const Duration(hours: 2)),
        priority: TaskPriority.high,
        category: TaskCategory.work,
        isCompleted: false,
        createdAt: now,
      );

      await tester.pumpWidget(buildTestApp(initialTasks: [task]));
      await tester.pumpAndSettle();

      expect(find.text('Chọn một công việc'), findsOneWidget);

      // Nhấn vào task -> hiển thị chi tiết ở cột bên phải
      await tester.tap(find.text('Công việc màn hình rộng'));
      await tester.pumpAndSettle();

      expect(find.text('Chi tiết hiển thị ở cột phải'), findsNWidgets(2));
      expect(find.text('Đánh dấu đã hoàn thành'), findsOneWidget);
    });
  });
}
