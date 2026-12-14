/// Các hằng số dùng chung trong toàn bộ ứng dụng To-Do.
class AppConstants {
  const AppConstants._();

  /// Tên các Hive box dùng để lưu trữ dữ liệu offline.
  static const String tasksBoxName = 'todo_tasks_box';
  static const String settingsBoxName = 'app_settings_box';
  static const String settingsKey = 'user_settings';

  /// Khoảng thời gian nhắc nhở trước hạn chót (15 phút).
  static const Duration reminderLeadTime = Duration(minutes: 15);

  /// Thông tin kênh thông báo cho Android.
  static const String notificationChannelId = 'todo_deadline_reminders';
  static const String notificationChannelName = 'Nhắc nhở công việc';
  static const String notificationChannelDescription =
      'Thông báo nhắc nhở trước hạn chót công việc 15 phút';

  /// Breakpoint responsive cho giao diện 2 cột (tablet / web).
  static const double tabletBreakpoint = 840.0;
}
