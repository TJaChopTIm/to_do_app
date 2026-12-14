import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:to_do_app/core/services/notification_service.dart';
import 'package:to_do_app/data/models/app_settings.dart';
import 'package:to_do_app/data/models/todo_enums.dart';
import 'package:to_do_app/data/models/todo_task.dart';
import 'package:to_do_app/data/repositories/settings_repository.dart';
import 'package:to_do_app/data/repositories/todo_repository.dart';
import 'package:to_do_app/features/todo/providers/settings_providers.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

class InMemoryTodoRepository implements TodoRepository {
  InMemoryTodoRepository([List<TodoTask>? initial]) {
    if (initial != null) {
      for (final task in initial) {
        _store[task.id] = task;
      }
    }
  }

  final Map<String, TodoTask> _store = {};

  @override
  Future<List<TodoTask>> getAllTasks() async => _store.values.toList();

  @override
  Future<TodoTask?> getTaskById(String id) async => _store[id];

  @override
  Future<void> addTask(TodoTask task) async => _store[task.id] = task;

  @override
  Future<void> updateTask(TodoTask task) async => _store[task.id] = task;

  @override
  Future<void> deleteTask(String id) async => _store.remove(id);

  @override
  Future<int> deleteCompletedTasks() async {
    final ids = _store.values
        .where((t) => t.isCompleted)
        .map((t) => t.id)
        .toList();
    for (final id in ids) {
      _store.remove(id);
    }
    return ids.length;
  }
}

class InMemorySettingsRepository implements SettingsRepository {
  AppSettings _settings = const AppSettings();

  @override
  Future<AppSettings> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    _settings = settings;
  }
}

class FakeNotificationService implements NotificationService {
  final List<String> scheduledTaskIds = [];
  final List<String> cancelledTaskIds = [];
  int cancelAllCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> scheduleTaskReminder(
    TodoTask task, {
    required bool enabled,
  }) async {
    if (enabled && !task.isCompleted) {
      scheduledTaskIds.add(task.id);
    } else {
      cancelledTaskIds.add(task.id);
    }
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    cancelledTaskIds.add(taskId);
  }

  @override
  Future<void> cancelAllReminders() async {
    cancelAllCalls++;
  }
}

void main() {
  late InMemoryTodoRepository todoRepo;
  late InMemorySettingsRepository settingsRepo;
  late FakeNotificationService notificationService;
  late ProviderContainer container;

  ProviderContainer createContainer(List<TodoTask> initialTasks) {
    todoRepo = InMemoryTodoRepository(initialTasks);
    settingsRepo = InMemorySettingsRepository();
    notificationService = FakeNotificationService();
    return ProviderContainer(
      overrides: [
        todoRepositoryProvider.overrideWithValue(todoRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
    );
  }

  tearDown(() {
    container.dispose();
  });

  group('TodoListNotifier & derived providers', () {
    test('thêm, hoàn thành, xóa và hoàn tác công việc hoạt động chính xác',
        () async {
      container = createContainer([]);
      await container.read(todoListProvider.future);

      final notifier = container.read(todoListProvider.notifier);
      final created = await notifier.addTask(
        title: 'Học Flutter Riverpod',
        description: 'Làm bài tập thực hành',
        dueDate: DateTime.now().add(const Duration(hours: 2)),
        priority: TaskPriority.high,
        category: TaskCategory.study,
      );

      expect(container.read(todoListProvider).valueOrNull?.length, 1);
      expect(notificationService.scheduledTaskIds, contains(created.id));

      // Đánh dấu hoàn thành
      await notifier.toggleTaskCompletion(created.id);
      final toggled = container.read(taskByIdProvider(created.id));
      expect(toggled?.isCompleted, isTrue);
      expect(notificationService.cancelledTaskIds, contains(created.id));

      // Xóa và hoàn tác
      final deleted = await notifier.deleteTask(created.id);
      expect(deleted?.id, created.id);
      expect(container.read(todoListProvider).valueOrNull, isEmpty);

      await notifier.restoreTask(deleted!);
      expect(container.read(todoListProvider).valueOrNull?.length, 1);
    });

    test('lọc theo trạng thái, danh mục, từ khóa và sắp xếp đúng thứ tự',
        () async {
      final now = DateTime.now();
      final overdueTask = TodoTask(
        id: 'overdue',
        title: 'Nộp báo cáo quý',
        dueDate: now.subtract(const Duration(hours: 2)),
        priority: TaskPriority.medium,
        category: TaskCategory.work,
        isCompleted: false,
        createdAt: now.subtract(const Duration(days: 1)),
      );
      final activeHighTask = TodoTask(
        id: 'active_high',
        title: 'Ôn thi Dart 3',
        dueDate: now.add(const Duration(hours: 5)),
        priority: TaskPriority.high,
        category: TaskCategory.study,
        isCompleted: false,
        createdAt: now,
      );
      final completedTask = TodoTask(
        id: 'done',
        title: 'Mua đồ siêu thị',
        dueDate: now.add(const Duration(hours: 1)),
        priority: TaskPriority.low,
        category: TaskCategory.personal,
        isCompleted: true,
        createdAt: now,
      );

      container = createContainer([overdueTask, activeHighTask, completedTask]);
      await container.read(todoListProvider.future);

      // Thống kê tổng quan
      final stats = container.read(todoStatsProvider);
      expect(stats.total, 3);
      expect(stats.completed, 1);
      expect(stats.overdue, 1);
      expect(stats.progressPercent, 33);

      // Lọc quá hạn
      container.read(statusFilterProvider.notifier).state =
          TaskStatusFilter.overdue;
      expect(
        container.read(filteredTasksProvider).valueOrNull?.map((e) => e.id),
        ['overdue'],
      );

      // Lọc theo danh mục Học tập
      container.read(statusFilterProvider.notifier).state =
          TaskStatusFilter.all;
      container.read(categoryFilterProvider.notifier).state =
          TaskCategory.study;
      expect(
        container.read(filteredTasksProvider).valueOrNull?.map((e) => e.id),
        ['active_high'],
      );

      // Tìm kiếm theo tiêu đề
      container.read(categoryFilterProvider.notifier).state = null;
      container.read(searchQueryProvider.notifier).state = 'báo cáo';
      expect(
        container.read(filteredTasksProvider).valueOrNull?.map((e) => e.id),
        ['overdue'],
      );

      // Sắp xếp theo mức ưu tiên (Cao -> Trung bình -> Thấp, task xong xuống cuối)
      container.read(searchQueryProvider.notifier).state = '';
      container.read(sortOptionProvider.notifier).state =
          TaskSortOption.priority;
      expect(
        container.read(filteredTasksProvider).valueOrNull?.map((e) => e.id),
        ['active_high', 'overdue', 'done'],
      );
    });

    test('deleteCompletedTasks chỉ xóa các task đã hoàn thành', () async {
      final now = DateTime.now();
      container = createContainer([
        TodoTask(
          id: '1',
          title: 'Xong 1',
          dueDate: now.add(const Duration(hours: 1)),
          isCompleted: true,
          createdAt: now,
        ),
        TodoTask(
          id: '2',
          title: 'Chưa xong',
          dueDate: now.add(const Duration(hours: 2)),
          isCompleted: false,
          createdAt: now,
        ),
      ]);
      await container.read(todoListProvider.future);

      final count =
          await container.read(todoListProvider.notifier).deleteCompletedTasks();

      expect(count, 1);
      final remaining = container.read(todoListProvider).valueOrNull ?? [];
      expect(remaining.length, 1);
      expect(remaining.first.id, '2');
    });
  });
}
