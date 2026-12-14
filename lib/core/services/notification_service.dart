import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:to_do_app/core/constants/app_constants.dart';
import 'package:to_do_app/core/utils/date_formatter.dart';
import 'package:to_do_app/data/models/todo_task.dart';

/// Interface dịch vụ thông báo cục bộ giúp dễ dàng mock khi viết unit test.
abstract class NotificationService {
  Future<void> initialize();
  Future<void> scheduleTaskReminder(TodoTask task, {required bool enabled});
  Future<void> cancelTaskReminder(String taskId);
  Future<void> cancelAllReminders();
}

/// Triển khai thông báo nhắc nhở cục bộ trước hạn chót 15 phút (Android & iOS).
/// Trên nền tảng Web, `flutter_local_notifications` không hỗ trợ lập lịch nền nên sẽ bỏ qua an toàn.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _isInitialized = false;

  @override
  Future<void> initialize() async {
    if (kIsWeb || _isInitialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _plugin.initialize(initSettings);

      // Yêu cầu quyền thông báo trên Android 13+.
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      _isInitialized = true;
    } catch (e) {
      debugPrint('Không thể khởi tạo thông báo cục bộ: $e');
    }
  }

  /// Chuyển đổi taskId (UUID) thành số nguyên dương ổn định dùng làm notification ID.
  int _notificationIdFor(String taskId) {
    return taskId.hashCode & 0x7fffffff;
  }

  @override
  Future<void> scheduleTaskReminder(
    TodoTask task, {
    required bool enabled,
  }) async {
    if (kIsWeb) return;
    if (!_isInitialized) {
      await initialize();
    }
    if (!_isInitialized) return;

    final notificationId = _notificationIdFor(task.id);

    // Nếu người dùng tắt thông báo hoặc task đã hoàn thành -> hủy lịch nhắc hiện có.
    if (!enabled || task.isCompleted) {
      await _plugin.cancel(notificationId);
      return;
    }

    // Lập lịch nhắc nhở trước hạn chót 15 phút.
    final reminderTime = task.dueDate.subtract(AppConstants.reminderLeadTime);
    if (!reminderTime.isAfter(DateTime.now())) {
      await _plugin.cancel(notificationId);
      return;
    }

    final scheduledDate = tz.TZDateTime.from(reminderTime, tz.local);

    const androidDetails = AndroidNotificationDetails(
      AppConstants.notificationChannelId,
      AppConstants.notificationChannelName,
      channelDescription: AppConstants.notificationChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    try {
      await _plugin.zonedSchedule(
        notificationId,
        'Sắp đến hạn: ${task.title}',
        'Còn 15 phút nữa đến hạn chót (${DateFormatter.formatTime(task.dueDate)})',
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Lỗi khi lập lịch thông báo cho task ${task.id}: $e');
    }
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    if (kIsWeb || !_isInitialized) return;
    try {
      await _plugin.cancel(_notificationIdFor(taskId));
    } catch (e) {
      debugPrint('Lỗi khi hủy thông báo cho task $taskId: $e');
    }
  }

  @override
  Future<void> cancelAllReminders() async {
    if (kIsWeb || !_isInitialized) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Lỗi khi hủy tất cả thông báo: $e');
    }
  }
}
