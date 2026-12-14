import 'package:to_do_app/data/datasources/todo_local_datasource.dart';
import 'package:to_do_app/data/models/todo_task.dart';
import 'package:to_do_app/data/repositories/todo_repository.dart';

/// Triển khai `TodoRepository` lưu trữ offline bằng Hive.
class LocalTodoRepository implements TodoRepository {
  LocalTodoRepository(this._localDatasource);

  final TodoLocalDatasource _localDatasource;

  @override
  Future<List<TodoTask>> getAllTasks() async {
    return _localDatasource.getAllTasks();
  }

  @override
  Future<TodoTask?> getTaskById(String id) async {
    return _localDatasource.getTaskById(id);
  }

  @override
  Future<void> addTask(TodoTask task) async {
    await _localDatasource.saveTask(task);
  }

  @override
  Future<void> updateTask(TodoTask task) async {
    await _localDatasource.saveTask(task);
  }

  @override
  Future<void> deleteTask(String id) async {
    await _localDatasource.deleteTask(id);
  }

  @override
  Future<int> deleteCompletedTasks() async {
    final completedIds = _localDatasource
        .getAllTasks()
        .where((task) => task.isCompleted)
        .map((task) => task.id)
        .toList();

    if (completedIds.isEmpty) return 0;
    await _localDatasource.deleteTasks(completedIds);
    return completedIds.length;
  }
}
