import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:to_do_app/data/models/todo_enums.dart';

part 'todo_task.freezed.dart';
part 'todo_task.g.dart';

/// Mô hình dữ liệu bất biến (immutable) cho một công việc (Task).
/// Sử dụng `freezed` + `json_serializable` để tự động sinh `copyWith`, equality và JSON mapping.
@freezed
class TodoTask with _$TodoTask {
  const TodoTask._();

  const factory TodoTask({
    required String id,
    required String title,
    String? description,
    required DateTime dueDate,
    @Default(TaskPriority.medium) TaskPriority priority,
    @Default(TaskCategory.personal) TaskCategory category,
    @Default(false) bool isCompleted,
    required DateTime createdAt,
    DateTime? updatedAt,
  }) = _TodoTask;

  factory TodoTask.fromJson(Map<String, dynamic> json) =>
      _$TodoTaskFromJson(json);

  /// Kiểm tra công việc có đang quá hạn hay không (chưa xong và đã qua `dueDate`).
  bool isOverdueAt(DateTime referenceTime) {
    return !isCompleted && dueDate.isBefore(referenceTime);
  }

  bool get isOverdue => isOverdueAt(DateTime.now());
}
