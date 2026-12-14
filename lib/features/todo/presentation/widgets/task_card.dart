import 'package:flutter/material.dart';

import 'package:to_do_app/core/utils/date_formatter.dart';
import 'package:to_do_app/data/models/todo_task.dart';

/// Thẻ hiển thị một công việc hỗ trợ:
/// - Vuốt sang trái để xóa (`Dismissible`)
/// - Checkbox đánh dấu hoàn thành kèm hiệu ứng gạch ngang mượt mà
/// - Màu sắc phân biệt theo mức độ ưu tiên (Đỏ / Cam / Xanh)
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onToggleComplete,
    required this.onTap,
    required this.onDismissed,
    this.isSelected = false,
  });

  final TodoTask task;
  final VoidCallback onToggleComplete;
  final VoidCallback onTap;
  final VoidCallback onDismissed;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final priorityColor = task.priority.color;
    final isOverdue = task.isOverdue;

    return Dismissible(
      key: ValueKey('dismiss_${task.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Xóa',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onErrorContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.delete_outline_rounded,
              color: colorScheme.onErrorContainer,
            ),
          ],
        ),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: colorScheme.primary, width: 2)
              : null,
        ),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Thanh màu chỉ báo mức độ ưu tiên bên trái
                  Container(
                    width: 5,
                    color: task.isCompleted
                        ? priorityColor.withValues(alpha: 0.35)
                        : priorityColor,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            key: Key('checkbox_${task.id}'),
                            value: task.isCompleted,
                            onChanged: (_) => onToggleComplete(),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 220),
                              opacity: task.isCompleted ? 0.58 : 1.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 2),
                                  // Tiêu đề với hiệu ứng gạch ngang khi hoàn thành
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 220),
                                    style: (theme.textTheme.titleMedium ??
                                            const TextStyle())
                                        .copyWith(
                                      fontWeight: FontWeight.w600,
                                      decoration: task.isCompleted
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                      decorationThickness: 2,
                                      color: colorScheme.onSurface,
                                    ),
                                    child: Text(
                                      task.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (task.description != null &&
                                      task.description!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      task.description!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      // Nhãn hạn chót
                                      _MetaChip(
                                        icon: isOverdue
                                            ? Icons.error_outline_rounded
                                            : Icons.schedule_rounded,
                                        label: DateFormatter
                                            .formatRelativeDeadline(
                                          task.dueDate,
                                        ),
                                        color: isOverdue
                                            ? colorScheme.error
                                            : colorScheme.onSurfaceVariant,
                                        backgroundColor: isOverdue
                                            ? colorScheme.errorContainer
                                                .withValues(alpha: 0.65)
                                            : colorScheme
                                                .surfaceContainerHighest
                                                .withValues(alpha: 0.6),
                                      ),
                                      // Nhãn mức ưu tiên
                                      _MetaChip(
                                        icon: task.priority.icon,
                                        label: task.priority.label,
                                        color: priorityColor,
                                        backgroundColor: priorityColor
                                            .withValues(alpha: 0.12),
                                      ),
                                      // Nhãn danh mục
                                      _MetaChip(
                                        icon: task.category.icon,
                                        label: task.category.label,
                                        color: colorScheme.primary,
                                        backgroundColor: colorScheme
                                            .primaryContainer
                                            .withValues(alpha: 0.45),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
