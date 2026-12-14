import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:to_do_app/data/models/todo_enums.dart';
import 'package:to_do_app/data/models/todo_task.dart';
import 'package:to_do_app/data/repositories/todo_repository.dart';
import 'package:to_do_app/features/todo/providers/settings_providers.dart';

/// Provider cho TodoRepository — được override trong `main.dart` (hoặc thay bằng Firestore về sau).
final todoRepositoryProvider = Provider<TodoRepository>((ref) {
  throw UnimplementedError(
    'todoRepositoryProvider phải được override trong ProviderScope.',
  );
});

/// Thống kê tổng quan công việc hiển thị ở đầu màn hình Home.
class TodoStats {
  const TodoStats({
    required this.total,
    required this.completed,
    required this.overdue,
  });

  final int total;
  final int completed;
  final int overdue;

  int get active => total - completed;

  /// Tiến độ hoàn thành trong khoảng [0.0, 1.0].
  double get progress => total == 0 ? 0.0 : completed / total;

  int get progressPercent => (progress * 100).round();
}

/// AsyncNotifier quản lý toàn bộ thao tác CRUD công việc + đồng bộ lịch nhắc nhở.
class TodoListNotifier extends AsyncNotifier<List<TodoTask>> {
  static const _uuid = Uuid();

  @override
  Future<List<TodoTask>> build() async {
    final repository = ref.watch(todoRepositoryProvider);
    final tasks = await repository.getAllTasks();
    return tasks;
  }

  /// Tạo mới công việc và đặt lịch nhắc nhở trước hạn chót 15 phút.
  Future<TodoTask> addTask({
    required String title,
    String? description,
    required DateTime dueDate,
    required TaskPriority priority,
    required TaskCategory category,
  }) async {
    final now = DateTime.now();
    final trimmedDesc = description?.trim();
    final newTask = TodoTask(
      id: _uuid.v4(),
      title: title.trim(),
      description: (trimmedDesc == null || trimmedDesc.isEmpty)
          ? null
          : trimmedDesc,
      dueDate: dueDate,
      priority: priority,
      category: category,
      isCompleted: false,
      createdAt: now,
      updatedAt: now,
    );

    final repository = ref.read(todoRepositoryProvider);
    await repository.addTask(newTask);

    final notificationsEnabled = ref.read(settingsProvider).notificationsEnabled;
    await ref.read(notificationServiceProvider).scheduleTaskReminder(
          newTask,
          enabled: notificationsEnabled,
        );

    final current = state.valueOrNull ?? [];
    state = AsyncData([...current, newTask]);
    return newTask;
  }

  /// Khôi phục công việc vừa xóa (dùng cho nút "Hoàn tác" trên SnackBar).
  Future<void> restoreTask(TodoTask task) async {
    final repository = ref.read(todoRepositoryProvider);
    await repository.addTask(task);

    final notificationsEnabled = ref.read(settingsProvider).notificationsEnabled;
    await ref.read(notificationServiceProvider).scheduleTaskReminder(
          task,
          enabled: notificationsEnabled,
        );

    final current = state.valueOrNull ?? [];
    final exists = current.any((item) => item.id == task.id);
    if (!exists) {
      state = AsyncData([...current, task]);
    }
  }

  /// Cập nhật thông tin công việc và đồng bộ lại thông báo nhắc nhở.
  Future<void> updateTask(TodoTask updatedTask) async {
    final trimmedDesc = updatedTask.description?.trim();
    final normalized = updatedTask.copyWith(
      title: updatedTask.title.trim(),
      description: (trimmedDesc == null || trimmedDesc.isEmpty)
          ? null
          : trimmedDesc,
      updatedAt: DateTime.now(),
    );

    final repository = ref.read(todoRepositoryProvider);
    await repository.updateTask(normalized);

    final notificationsEnabled = ref.read(settingsProvider).notificationsEnabled;
    await ref.read(notificationServiceProvider).scheduleTaskReminder(
          normalized,
          enabled: notificationsEnabled,
        );

    final current = state.valueOrNull ?? [];
    state = AsyncData([
      for (final task in current)
        if (task.id == normalized.id) normalized else task,
    ]);
  }

  /// Đổi trạng thái hoàn thành / chưa hoàn thành của một công việc.
  Future<void> toggleTaskCompletion(String id) async {
    final current = state.valueOrNull ?? [];
    final index = current.indexWhere((task) => task.id == id);
    if (index == -1) return;

    final target = current[index];
    final toggled = target.copyWith(
      isCompleted: !target.isCompleted,
      updatedAt: DateTime.now(),
    );

    final repository = ref.read(todoRepositoryProvider);
    await repository.updateTask(toggled);

    final notificationsEnabled = ref.read(settingsProvider).notificationsEnabled;
    await ref.read(notificationServiceProvider).scheduleTaskReminder(
          toggled,
          enabled: notificationsEnabled,
        );

    final updatedList = [...current];
    updatedList[index] = toggled;
    state = AsyncData(updatedList);
  }

  /// Xóa một công việc và hủy lịch nhắc nhở tương ứng. Trả về task đã xóa để hỗ trợ Hoàn tác.
  Future<TodoTask?> deleteTask(String id) async {
    final current = state.valueOrNull ?? [];
    TodoTask? deletedTask;
    for (final task in current) {
      if (task.id == id) {
        deletedTask = task;
        break;
      }
    }

    final repository = ref.read(todoRepositoryProvider);
    await repository.deleteTask(id);
    await ref.read(notificationServiceProvider).cancelTaskReminder(id);

    state = AsyncData(current.where((task) => task.id != id).toList());

    // Nếu task đang được chọn ở giao diện 2 cột bị xóa thì bỏ chọn.
    if (ref.read(selectedTaskIdProvider) == id) {
      ref.read(selectedTaskIdProvider.notifier).state = null;
    }

    return deletedTask;
  }

  /// Xóa toàn bộ công việc đã hoàn thành (gọi từ màn hình Cài đặt).
  Future<int> deleteCompletedTasks() async {
    final current = state.valueOrNull ?? [];
    final completedTasks = current.where((task) => task.isCompleted).toList();
    if (completedTasks.isEmpty) return 0;

    final repository = ref.read(todoRepositoryProvider);
    final deletedCount = await repository.deleteCompletedTasks();

    final notificationService = ref.read(notificationServiceProvider);
    for (final task in completedTasks) {
      await notificationService.cancelTaskReminder(task.id);
    }

    final remaining = current.where((task) => !task.isCompleted).toList();
    state = AsyncData(remaining);

    final selectedId = ref.read(selectedTaskIdProvider);
    if (selectedId != null &&
        completedTasks.any((task) => task.id == selectedId)) {
      ref.read(selectedTaskIdProvider.notifier).state = null;
    }

    return deletedCount;
  }

  /// Lập lịch lại nhắc nhở cho toàn bộ công việc chưa hoàn thành (khi bật lại thông báo).
  Future<void> rescheduleAllNotifications() async {
    final notificationsEnabled = ref.read(settingsProvider).notificationsEnabled;
    final current = state.valueOrNull ?? [];
    final notificationService = ref.read(notificationServiceProvider);

    for (final task in current) {
      if (!task.isCompleted) {
        await notificationService.scheduleTaskReminder(
          task,
          enabled: notificationsEnabled,
        );
      }
    }
  }
}

final todoListProvider =
    AsyncNotifierProvider<TodoListNotifier, List<TodoTask>>(
  TodoListNotifier.new,
);

/// Từ khóa tìm kiếm theo tiêu đề công việc.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Bộ lọc trạng thái: Tất cả / Đang làm / Đã xong / Quá hạn.
final statusFilterProvider =
    StateProvider<TaskStatusFilter>((ref) => TaskStatusFilter.all);

/// Bộ lọc danh mục (`null` = tất cả danh mục).
final categoryFilterProvider = StateProvider<TaskCategory?>((ref) => null);

/// Tùy chọn sắp xếp: Hạn chót hoặc Mức ưu tiên.
final sortOptionProvider =
    StateProvider<TaskSortOption>((ref) => TaskSortOption.dueDate);

/// ID của công việc đang chọn trên màn hình rộng (tablet / web 2 cột).
final selectedTaskIdProvider = StateProvider<String?>((ref) => null);

/// Danh sách công việc đã áp dụng đầy đủ tìm kiếm, lọc trạng thái, lọc danh mục và sắp xếp.
final filteredTasksProvider = Provider<AsyncValue<List<TodoTask>>>((ref) {
  final tasksAsync = ref.watch(todoListProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final statusFilter = ref.watch(statusFilterProvider);
  final categoryFilter = ref.watch(categoryFilterProvider);
  final sortOption = ref.watch(sortOptionProvider);

  return tasksAsync.whenData((tasks) {
    final now = DateTime.now();

    final filtered = tasks.where((task) {
      // 1. Lọc theo từ khóa tiêu đề.
      if (query.isNotEmpty && !task.title.toLowerCase().contains(query)) {
        return false;
      }

      // 2. Lọc theo trạng thái.
      final matchesStatus = switch (statusFilter) {
        TaskStatusFilter.all => true,
        TaskStatusFilter.active => !task.isCompleted,
        TaskStatusFilter.completed => task.isCompleted,
        TaskStatusFilter.overdue => task.isOverdueAt(now),
      };
      if (!matchesStatus) return false;

      // 3. Lọc theo danh mục.
      if (categoryFilter != null && task.category != categoryFilter) {
        return false;
      }

      return true;
    }).toList();

    // 4. Sắp xếp: ưu tiên đưa task chưa xong lên trên task đã xong, sau đó theo tiêu chí chọn.
    filtered.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return switch (sortOption) {
        TaskSortOption.dueDate => a.dueDate.compareTo(b.dueDate),
        TaskSortOption.priority => () {
            final priorityDiff =
                b.priority.sortWeight.compareTo(a.priority.sortWeight);
            if (priorityDiff != 0) return priorityDiff;
            return a.dueDate.compareTo(b.dueDate);
          }(),
      };
    });

    return filtered;
  });
});

/// Thống kê tổng số task, số đã xong và % tiến độ.
final todoStatsProvider = Provider<TodoStats>((ref) {
  final tasks = ref.watch(todoListProvider).valueOrNull ?? [];
  final now = DateTime.now();
  final total = tasks.length;
  final completed = tasks.where((t) => t.isCompleted).length;
  final overdue = tasks.where((t) => t.isOverdueAt(now)).length;

  return TodoStats(
    total: total,
    completed: completed,
    overdue: overdue,
  );
});

/// Tra cứu nhanh một công việc theo ID từ danh sách hiện tại.
final taskByIdProvider = Provider.family<TodoTask?, String>((ref, id) {
  final tasks = ref.watch(todoListProvider).valueOrNull ?? [];
  for (final task in tasks) {
    if (task.id == id) return task;
  }
  return null;
});
