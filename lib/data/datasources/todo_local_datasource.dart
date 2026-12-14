import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'package:to_do_app/data/models/todo_task.dart';

/// Nguồn dữ liệu cục bộ sử dụng Hive Box lưu trữ danh sách công việc dạng JSON.
/// Lưu dạng JSON string giúp tương thích 100% giữa Android, iOS, Web và dễ chuyển đổi sang Firestore.
class TodoLocalDatasource {
  TodoLocalDatasource(this._box);

  final Box<String> _box;

  List<TodoTask> getAllTasks() {
    final tasks = <TodoTask>[];
    for (final raw in _box.values) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        tasks.add(TodoTask.fromJson(map));
      } catch (_) {
        // Bỏ qua bản ghi hỏng nếu có để không làm crash ứng dụng.
      }
    }
    return tasks;
  }

  TodoTask? getTaskById(String id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    try {
      return TodoTask.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTask(TodoTask task) async {
    await _box.put(task.id, jsonEncode(task.toJson()));
  }

  Future<void> deleteTask(String id) async {
    await _box.delete(id);
  }

  Future<void> deleteTasks(Iterable<String> ids) async {
    await _box.deleteAll(ids);
  }

  Future<void> clearAll() async {
    await _box.clear();
  }
}
