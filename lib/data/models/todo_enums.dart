import 'package:flutter/material.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:to_do_app/core/theme/app_theme.dart';

/// Mức độ ưu tiên của công việc.
enum TaskPriority {
  @JsonValue('low')
  low,
  @JsonValue('medium')
  medium,
  @JsonValue('high')
  high;

  String get label => switch (this) {
        TaskPriority.low => 'Thấp',
        TaskPriority.medium => 'Trung bình',
        TaskPriority.high => 'Cao',
      };

  Color get color => switch (this) {
        TaskPriority.low => AppTheme.lowPriorityColor,
        TaskPriority.medium => AppTheme.mediumPriorityColor,
        TaskPriority.high => AppTheme.highPriorityColor,
      };

  IconData get icon => switch (this) {
        TaskPriority.low => Icons.arrow_downward_rounded,
        TaskPriority.medium => Icons.drag_handle_rounded,
        TaskPriority.high => Icons.priority_high_rounded,
      };

  /// Trọng số sắp xếp: Cao (3) > Trung bình (2) > Thấp (1).
  int get sortWeight => switch (this) {
        TaskPriority.low => 1,
        TaskPriority.medium => 2,
        TaskPriority.high => 3,
      };
}

/// Danh mục phân loại công việc.
enum TaskCategory {
  @JsonValue('work')
  work,
  @JsonValue('personal')
  personal,
  @JsonValue('study')
  study,
  @JsonValue('other')
  other;

  String get label => switch (this) {
        TaskCategory.work => 'Công việc',
        TaskCategory.personal => 'Cá nhân',
        TaskCategory.study => 'Học tập',
        TaskCategory.other => 'Khác',
      };

  IconData get icon => switch (this) {
        TaskCategory.work => Icons.work_outline_rounded,
        TaskCategory.personal => Icons.person_outline_rounded,
        TaskCategory.study => Icons.school_outlined,
        TaskCategory.other => Icons.category_outlined,
      };
}

/// Bộ lọc trạng thái công việc trên màn hình Home.
enum TaskStatusFilter {
  all,
  active,
  completed,
  overdue;

  String get label => switch (this) {
        TaskStatusFilter.all => 'Tất cả',
        TaskStatusFilter.active => 'Đang làm',
        TaskStatusFilter.completed => 'Đã xong',
        TaskStatusFilter.overdue => 'Quá hạn',
      };
}

/// Tùy chọn sắp xếp danh sách công việc.
enum TaskSortOption {
  dueDate,
  priority;

  String get label => switch (this) {
        TaskSortOption.dueDate => 'Hạn chót',
        TaskSortOption.priority => 'Mức ưu tiên',
      };
}
