import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:to_do_app/features/todo/presentation/widgets/empty_state.dart';
import 'package:to_do_app/features/todo/presentation/widgets/task_detail_panel.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

/// Màn hình xem chi tiết công việc (dùng trên điện thoại hoặc khi truy cập trực tiếp qua URL).
class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  final String taskId;

  Future<void> _confirmAndDelete(
    BuildContext context,
    WidgetRef ref,
    String title,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa công việc?'),
        content: Text('Bạn có chắc chắn muốn xóa "$title" không?'),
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

    if (confirmed != true || !context.mounted) return;

    final deleted = await ref.read(todoListProvider.notifier).deleteTask(taskId);
    if (!context.mounted) return;

    if (deleted != null) {
      ScaffoldMessenger.of(context).showSnackBar(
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
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = ref.watch(taskByIdProvider(taskId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết công việc'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: task == null
              ? EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Không tìm thấy công việc',
                  subtitle: 'Công việc này có thể đã bị xóa trước đó.',
                  actionLabel: 'Quay lại danh sách',
                  onAction: () => context.go('/'),
                )
              : TaskDetailPanel(
                  task: task,
                  onToggleComplete: () {
                    ref
                        .read(todoListProvider.notifier)
                        .toggleTaskCompletion(task.id);
                  },
                  onEdit: () => context.push('/task/${task.id}/edit'),
                  onDelete: () => _confirmAndDelete(context, ref, task.title),
                ),
        ),
      ),
    );
  }
}
