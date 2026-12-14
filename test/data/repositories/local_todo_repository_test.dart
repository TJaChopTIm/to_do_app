import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:to_do_app/data/datasources/todo_local_datasource.dart';
import 'package:to_do_app/data/models/todo_enums.dart';
import 'package:to_do_app/data/models/todo_task.dart';
import 'package:to_do_app/data/repositories/local_todo_repository.dart';

void main() {
  late Directory tempDir;
  late Box<String> box;
  late LocalTodoRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('todo_repo_test_');
    Hive.init(tempDir.path);
    box = await Hive.openBox<String>('test_tasks_box');
    repository = LocalTodoRepository(TodoLocalDatasource(box));
  });

  tearDown(() async {
    await box.close();
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  TodoTask buildTask({
    required String id,
    String title = 'Viết báo cáo',
    bool isCompleted = false,
  }) {
    final now = DateTime(2026, 12, 14, 10, 0);
    return TodoTask(
      id: id,
      title: title,
      description: 'Mô tả cho $title',
      dueDate: now.add(const Duration(hours: 3)),
      priority: TaskPriority.high,
      category: TaskCategory.work,
      isCompleted: isCompleted,
      createdAt: now,
    );
  }

  group('LocalTodoRepository', () {
    test('thêm mới và truy xuất danh sách công việc từ Hive', () async {
      final task1 = buildTask(id: '1', title: 'Task 1');
      final task2 = buildTask(id: '2', title: 'Task 2');

      await repository.addTask(task1);
      await repository.addTask(task2);

      final all = await repository.getAllTasks();
      expect(all.length, 2);
      expect(await repository.getTaskById('1'), equals(task1));
      expect(await repository.getTaskById('2'), equals(task2));
    });

    test('cập nhật công việc lưu đè đúng theo ID', () async {
      final task = buildTask(id: '1', title: 'Ban đầu');
      await repository.addTask(task);

      final updated = task.copyWith(title: 'Đã cập nhật', isCompleted: true);
      await repository.updateTask(updated);

      final fetched = await repository.getTaskById('1');
      expect(fetched, equals(updated));
      expect(fetched?.isCompleted, isTrue);
    });

    test('xóa một công việc theo ID', () async {
      final task = buildTask(id: '1');
      await repository.addTask(task);

      await repository.deleteTask('1');

      expect(await repository.getTaskById('1'), isNull);
      expect(await repository.getAllTasks(), isEmpty);
    });

    test('xóa toàn bộ công việc đã hoàn thành và giữ lại công việc chưa xong',
        () async {
      await repository.addTask(buildTask(id: '1', isCompleted: true));
      await repository.addTask(buildTask(id: '2', isCompleted: false));
      await repository.addTask(buildTask(id: '3', isCompleted: true));

      final deletedCount = await repository.deleteCompletedTasks();

      expect(deletedCount, 2);
      final remaining = await repository.getAllTasks();
      expect(remaining.length, 1);
      expect(remaining.first.id, '2');
    });
  });
}
