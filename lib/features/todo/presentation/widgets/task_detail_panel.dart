import 'package:flutter/material.dart';

import 'package:to_do_app/core/utils/date_formatter.dart';
import 'package:to_do_app/data/models/todo_task.dart';

/// Nội dung chi tiết một công việc — dùng chung cho màn hình `TaskDetailScreen`
/// (di động) và cột bên phải của `HomeScreen` (tablet / web 2 cột).
class TaskDetailPanel extends StatelessWidget {
  const TaskDetailPanel({
    super.key,
    required this.task,
    required this.onToggleComplete,
    required this.onEdit,
    required this.onDelete,
  });

  final TodoTask task;
  final VoidCallback onToggleComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final priorityColor = task.priority.color;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Trạng thái & nút hoàn thành nhanh
          Row(
            children: [
              _StatusBadge(task: task),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Sửa'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  side: BorderSide(
                    color: colorScheme.error.withValues(alpha: 0.5),
                  ),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Xóa'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Tiêu đề công việc
          Text(
            task.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              decoration: task.isCompleted
                  ? TextDecoration.lineThrough
                  : TextDecoration.none,
            ),
          ),
          const SizedBox(height: 16),

          // Thông tin chi tiết trong thẻ bo góc
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _DetailInfoRow(
                    icon: Icons.event_rounded,
                    label: 'Hạn chót',
                    value: DateFormatter.formatDateTime(task.dueDate),
                    valueColor: task.isOverdue ? colorScheme.error : null,
                  ),
                  const Divider(height: 24),
                  _DetailInfoRow(
                    icon: task.priority.icon,
                    iconColor: priorityColor,
                    label: 'Mức ưu tiên',
                    value: task.priority.label,
                    valueColor: priorityColor,
                  ),
                  const Divider(height: 24),
                  _DetailInfoRow(
                    icon: task.category.icon,
                    label: 'Danh mục',
                    value: task.category.label,
                  ),
                  const Divider(height: 24),
                  _DetailInfoRow(
                    icon: Icons.notifications_active_outlined,
                    label: 'Nhắc nhở',
                    value: task.isCompleted
                        ? 'Đã tắt (công việc đã xong)'
                        : 'Trước hạn chót 15 phút',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Mô tả công việc
          Text(
            'Mô tả',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: Text(
                (task.description == null || task.description!.isEmpty)
                    ? 'Không có mô tả cho công việc này.'
                    : task.description!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: (task.description == null || task.description!.isEmpty)
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.onSurface,
                  fontStyle:
                      (task.description == null || task.description!.isEmpty)
                          ? FontStyle.italic
                          : FontStyle.normal,
                  height: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Nút đổi trạng thái hoàn thành
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onToggleComplete,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                task.isCompleted
                    ? Icons.replay_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              label: Text(
                task.isCompleted
                    ? 'Đánh dấu chưa hoàn thành'
                    : 'Đánh dấu đã hoàn thành',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.task});

  final TodoTask task;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (String label, Color fg, Color bg, IconData icon) = task.isCompleted
        ? (
            'Đã hoàn thành',
            Colors.green.shade700,
            Colors.green.withValues(alpha: 0.14),
            Icons.check_circle_rounded,
          )
        : task.isOverdue
            ? (
                'Quá hạn',
                colorScheme.error,
                colorScheme.errorContainer,
                Icons.warning_amber_rounded,
              )
            : (
                'Đang làm',
                colorScheme.primary,
                colorScheme.primaryContainer.withValues(alpha: 0.7),
                Icons.timelapse_rounded,
              );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: iconColor ?? colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor ?? colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
