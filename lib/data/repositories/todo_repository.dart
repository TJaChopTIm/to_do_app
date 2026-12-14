import 'package:to_do_app/data/models/todo_task.dart';

/// Hợp đồng Repository trừu tượng hóa tầng lưu trữ công việc.
/// Nhờ tách riêng interface này, về sau có thể triển khai `FirestoreTodoRepository`
/// và thay thế qua Riverpod provider mà không cần sửa UI hay business logic.
abstract class TodoRepository {
  Future<List<TodoTask>> getAllTasks();
  Future<TodoTask?> getTaskById(String id);
  Future<void> addTask(TodoTask task);
  Future<void> updateTask(TodoTask task);
  Future<void> deleteTask(String id);
  Future<int> deleteCompletedTasks();
}
