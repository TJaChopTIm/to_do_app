import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:to_do_app/core/utils/date_formatter.dart';
import 'package:to_do_app/data/models/todo_enums.dart';
import 'package:to_do_app/data/models/todo_task.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

/// Màn hình Thêm mới / Chỉnh sửa công việc với form validate,
/// chọn ngày/giờ hạn chót và dropdown mức ưu tiên & danh mục.
class TaskFormScreen extends ConsumerStatefulWidget {
  const TaskFormScreen({
    super.key,
    this.taskId,
  });

  final String? taskId;

  bool get isEditing => taskId != null;

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  TaskPriority _selectedPriority = TaskPriority.medium;
  TaskCategory _selectedCategory = TaskCategory.personal;
  TodoTask? _editingTask;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final existing = widget.taskId != null
        ? ref.read(taskByIdProvider(widget.taskId!))
        : null;
    _editingTask = existing;

    final defaultDueDate =
        existing?.dueDate ?? DateTime.now().add(const Duration(hours: 2));

    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _selectedDate = DateTime(
      defaultDueDate.year,
      defaultDueDate.month,
      defaultDueDate.day,
    );
    _selectedTime = TimeOfDay(
      hour: defaultDueDate.hour,
      minute: defaultDueDate.minute,
    );
    _selectedPriority = existing?.priority ?? TaskPriority.medium;
    _selectedCategory = existing?.category ?? TaskCategory.personal;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  DateTime get _combinedDueDate => DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('vi', 'VN'),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      final notifier = ref.read(todoListProvider.notifier);
      if (_editingTask != null) {
        final updated = _editingTask!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          dueDate: _combinedDueDate,
          priority: _selectedPriority,
          category: _selectedCategory,
        );
        await notifier.updateTask(updated);
      } else {
        final created = await notifier.addTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          dueDate: _combinedDueDate,
          priority: _selectedPriority,
          category: _selectedCategory,
        );
        ref.read(selectedTaskIdProvider.notifier).state = created.id;
      }

      if (mounted) {
        context.pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Chỉnh sửa công việc' : 'Thêm công việc mới',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Tiêu đề (bắt buộc)
                TextFormField(
                  key: const Key('task_title_field'),
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề công việc *',
                    hintText: 'Ví dụ: Hoàn thành báo cáo tuần',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập tiêu đề công việc';
                    }
                    if (value.trim().length > 120) {
                      return 'Tiêu đề không được vượt quá 120 ký tự';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Mô tả (tùy chọn)
                TextFormField(
                  key: const Key('task_description_field'),
                  controller: _descriptionController,
                  maxLines: 4,
                  minLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả (tùy chọn)',
                    hintText: 'Ghi chú thêm chi tiết, tài liệu liên quan...',
                    alignLabelWithHint: true,
                    prefixIcon: Padding(
                      padding: EdgeInsets.only(bottom: 48),
                      child: Icon(Icons.notes_rounded),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Hạn chót: Ngày + Giờ
                Text(
                  'Hạn chót',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Ngày',
                            prefixIcon: Icon(Icons.calendar_today_rounded),
                          ),
                          child: Text(
                            DateFormatter.formatFullDate(_selectedDate),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        onTap: _pickTime,
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Giờ',
                            prefixIcon: Icon(Icons.access_time_rounded),
                          ),
                          child: Text(
                            DateFormatter.formatTime(_combinedDueDate),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Tự động nhắc nhở trước hạn chót 15 phút',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Mức độ ưu tiên
                DropdownButtonFormField<TaskPriority>(
                  key: const Key('task_priority_dropdown'),
                  initialValue: _selectedPriority,
                  decoration: const InputDecoration(
                    labelText: 'Mức độ ưu tiên',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  items: TaskPriority.values.map((priority) {
                    return DropdownMenuItem<TaskPriority>(
                      value: priority,
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: priority.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(priority.label),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedPriority = value);
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Danh mục
                DropdownButtonFormField<TaskCategory>(
                  key: const Key('task_category_dropdown'),
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Danh mục',
                    prefixIcon: Icon(Icons.folder_outlined),
                  ),
                  items: TaskCategory.values.map((category) {
                    return DropdownMenuItem<TaskCategory>(
                      value: category,
                      child: Row(
                        children: [
                          Icon(category.icon, size: 18),
                          const SizedBox(width: 10),
                          Text(category.label),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCategory = value);
                    }
                  },
                ),
                const SizedBox(height: 28),

                // Nút lưu
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('save_task_button'),
                    onPressed: _isSaving ? null : _submit,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(
                      widget.isEditing ? 'Lưu thay đổi' : 'Tạo công việc',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
