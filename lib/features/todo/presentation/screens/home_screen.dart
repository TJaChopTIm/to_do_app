import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:to_do_app/core/constants/app_constants.dart';
import 'package:to_do_app/data/models/todo_enums.dart';
import 'package:to_do_app/data/models/todo_task.dart';
import 'package:to_do_app/features/todo/presentation/widgets/empty_state.dart';
import 'package:to_do_app/features/todo/presentation/widgets/filter_bar.dart';
import 'package:to_do_app/features/todo/presentation/widgets/stats_header.dart';
import 'package:to_do_app/features/todo/presentation/widgets/task_card.dart';
import 'package:to_do_app/features/todo/presentation/widgets/task_detail_panel.dart';
import 'package:to_do_app/features/todo/providers/settings_providers.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

/// Màn hình chính hiển thị thống kê, tìm kiếm, bộ lọc và danh sách công việc.
/// Tự động thích ứng 2 cột (master-detail) trên màn hình rộng (tablet / web).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _handleDeleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    TodoTask task,
  ) async {
    final deleted =
        await ref.read(todoListProvider.notifier).deleteTask(task.id);
    if (deleted == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Đã xóa "${deleted.title}"'),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () {
            ref.read(todoListProvider.notifier).restoreTask(deleted);
          },
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteTask(
    BuildContext context,
    WidgetRef ref,
    TodoTask task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa công việc?'),
        content: Text('Bạn có chắc chắn muốn xóa "${task.title}" không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await _handleDeleteWithUndo(context, ref, task);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final stats = ref.watch(todoStatsProvider);
    final filteredTasksAsync = ref.watch(filteredTasksProvider);
    final selectedTaskId = ref.watch(selectedTaskIdProvider);
    final hasActiveFilters = ref.watch(searchQueryProvider).trim().isNotEmpty ||
        ref.watch(statusFilterProvider) != TaskStatusFilter.all ||
        ref.watch(categoryFilterProvider) != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideLayout =
            constraints.maxWidth >= AppConstants.tabletBreakpoint;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Công việc của tôi'),
            actions: [
              IconButton(
                tooltip: settings.isDarkMode
                    ? 'Chuyển sang giao diện sáng'
                    : 'Chuyển sang giao diện tối',
                onPressed: () {
                  ref.read(settingsProvider.notifier).toggleDarkMode();
                },
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Icon(
                    settings.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    key: ValueKey(settings.isDarkMode),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Cài đặt',
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: isWideLayout
              ? _buildWideBody(
                  context: context,
                  ref: ref,
                  stats: stats,
                  filteredTasksAsync: filteredTasksAsync,
                  selectedTaskId: selectedTaskId,
                  hasActiveFilters: hasActiveFilters,
                )
              : _buildTaskListColumn(
                  context: context,
                  ref: ref,
                  stats: stats,
                  filteredTasksAsync: filteredTasksAsync,
                  isWideLayout: false,
                  selectedTaskId: null,
                  hasActiveFilters: hasActiveFilters,
                ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('add_task_fab'),
            onPressed: () => context.push('/task/new'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Thêm việc'),
          ),
        );
      },
    );
  }

  Widget _buildWideBody({
    required BuildContext context,
    required WidgetRef ref,
    required TodoStats stats,
    required AsyncValue<List<TodoTask>> filteredTasksAsync,
    required String? selectedTaskId,
    required bool hasActiveFilters,
  }) {
    final selectedTask = selectedTaskId != null
        ? ref.watch(taskByIdProvider(selectedTaskId))
        : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cột 1: Thống kê, bộ lọc và danh sách công việc
        SizedBox(
          width: 440,
          child: _buildTaskListColumn(
            context: context,
            ref: ref,
            stats: stats,
            filteredTasksAsync: filteredTasksAsync,
            isWideLayout: true,
            selectedTaskId: selectedTaskId,
            hasActiveFilters: hasActiveFilters,
          ),
        ),
        VerticalDivider(
          width: 1,
          color: Theme.of(context)
              .colorScheme
              .outlineVariant
              .withValues(alpha: 0.5),
        ),
        // Cột 2: Chi tiết công việc đang chọn
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: selectedTask == null
                ? EmptyState(
                    key: const ValueKey('wide_detail_empty'),
                    icon: Icons.touch_app_outlined,
                    title: 'Chọn một công việc',
                    subtitle:
                        'Nhấn vào một công việc ở danh sách bên trái để xem chi tiết, chỉnh sửa hoặc đánh dấu hoàn thành.',
                    actionLabel: 'Tạo công việc mới',
                    onAction: () => context.push('/task/new'),
                  )
                : KeyedSubtree(
                    key: ValueKey('detail_${selectedTask.id}'),
                    child: TaskDetailPanel(
                      task: selectedTask,
                      onToggleComplete: () {
                        ref
                            .read(todoListProvider.notifier)
                            .toggleTaskCompletion(selectedTask.id);
                      },
                      onEdit: () => context.push('/task/${selectedTask.id}/edit'),
                      onDelete: () =>
                          _confirmAndDeleteTask(context, ref, selectedTask),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildTaskListColumn({
    required BuildContext context,
    required WidgetRef ref,
    required TodoStats stats,
    required AsyncValue<List<TodoTask>> filteredTasksAsync,
    required bool isWideLayout,
    required String? selectedTaskId,
    required bool hasActiveFilters,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          StatsHeader(stats: stats),
          const SizedBox(height: 12),
          const FilterBar(),
          const SizedBox(height: 12),
          Expanded(
            child: filteredTasksAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Text('Đã xảy ra lỗi khi tải dữ liệu: $error'),
              ),
              data: (tasks) {
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: tasks.isEmpty
                      ? EmptyState(
                          key: ValueKey('empty_$hasActiveFilters'),
                          icon: hasActiveFilters
                              ? Icons.filter_alt_off_outlined
                              : Icons.checklist_rounded,
                          title: hasActiveFilters
                              ? 'Không tìm thấy công việc phù hợp'
                              : 'Chưa có công việc nào',
                          subtitle: hasActiveFilters
                              ? 'Thử thay đổi từ khóa tìm kiếm hoặc bỏ bớt bộ lọc hiện tại.'
                              : 'Nhấn nút "Thêm việc" để bắt đầu lên kế hoạch cho ngày hôm nay.',
                          actionLabel:
                              hasActiveFilters ? 'Đặt lại bộ lọc' : 'Thêm việc mới',
                          onAction: hasActiveFilters
                              ? () {
                                  ref.read(searchQueryProvider.notifier).state =
                                      '';
                                  ref.read(statusFilterProvider.notifier).state =
                                      TaskStatusFilter.all;
                                  ref
                                      .read(categoryFilterProvider.notifier)
                                      .state = null;
                                }
                              : () => context.push('/task/new'),
                        )
                      : ListView.separated(
                          key: const ValueKey('task_list_view'),
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: tasks.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final task = tasks[index];
                            return _AnimatedTaskItem(
                              key: ValueKey('animated_${task.id}'),
                              child: TaskCard(
                                task: task,
                                isSelected:
                                    isWideLayout && selectedTaskId == task.id,
                                onToggleComplete: () {
                                  ref
                                      .read(todoListProvider.notifier)
                                      .toggleTaskCompletion(task.id);
                                },
                                onTap: () {
                                  if (isWideLayout) {
                                    ref
                                        .read(selectedTaskIdProvider.notifier)
                                        .state = task.id;
                                  } else {
                                    context.push('/task/${task.id}');
                                  }
                                },
                                onDismissed: () =>
                                    _handleDeleteWithUndo(context, ref, task),
                              ),
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Implicit entrance animation nhẹ nhàng khi công việc mới xuất hiện trong danh sách.
class _AnimatedTaskItem extends StatelessWidget {
  const _AnimatedTaskItem({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 10),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}
