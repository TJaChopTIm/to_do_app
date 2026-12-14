import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:to_do_app/features/todo/providers/settings_providers.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

/// Màn hình Cài đặt:
/// - Chuyển đổi Light / Dark mode (lưu vào Hive)
/// - Bật / tắt thông báo nhắc nhở trước hạn chót 15 phút
/// - Xóa toàn bộ công việc đã hoàn thành
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmClearCompleted(
    BuildContext context,
    WidgetRef ref,
    int completedCount,
  ) async {
    if (completedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không có công việc đã hoàn thành nào để xóa.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa tất cả công việc đã xong?'),
        content: Text(
          'Hành động này sẽ xóa vĩnh viễn $completedCount công việc đã hoàn thành.',
        ),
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
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final deletedCount =
        await ref.read(todoListProvider.notifier).deleteCompletedTasks();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã xóa $deletedCount công việc đã hoàn thành.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final stats = ref.watch(todoStatsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cài đặt'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Nhóm giao diện
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        settings.isDarkMode
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                      ),
                      title: const Text('Chế độ tối (Dark Mode)'),
                      subtitle: const Text(
                        'Lưu tự động và áp dụng cho lần mở ứng dụng tiếp theo',
                      ),
                      value: settings.isDarkMode,
                      onChanged: (value) {
                        ref.read(settingsProvider.notifier).setDarkMode(value);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Nhóm thông báo
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_outlined),
                      title: const Text('Thông báo nhắc nhở'),
                      subtitle: Text(
                        kIsWeb
                            ? 'Hỗ trợ nhắc nhở cục bộ trước 15 phút trên Android và iOS'
                            : 'Nhắc nhở trước hạn chót công việc 15 phút',
                      ),
                      value: settings.notificationsEnabled,
                      onChanged: (value) async {
                        await ref
                            .read(settingsProvider.notifier)
                            .setNotificationsEnabled(value);
                        if (value) {
                          await ref
                              .read(todoListProvider.notifier)
                              .rescheduleAllNotifications();
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Nhóm quản lý dữ liệu
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.delete_sweep_outlined,
                    color: colorScheme.error,
                  ),
                  title: Text(
                    'Xóa toàn bộ công việc đã hoàn thành',
                    style: TextStyle(
                      color: colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Hiện có ${stats.completed} công việc đã hoàn thành',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _confirmClearCompleted(
                    context,
                    ref,
                    stats.completed,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
