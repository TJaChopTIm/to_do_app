import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:to_do_app/core/services/notification_service.dart';
import 'package:to_do_app/data/models/app_settings.dart';
import 'package:to_do_app/data/repositories/settings_repository.dart';

/// Provider cho SettingsRepository — được override trong `main.dart` sau khi mở Hive box.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  throw UnimplementedError(
    'settingsRepositoryProvider phải được override trong ProviderScope.',
  );
});

/// Provider cho dịch vụ thông báo cục bộ — có thể override bằng fake/mock khi test.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return LocalNotificationService();
});

/// StateNotifier quản lý chế độ sáng/tối và bật/tắt thông báo nhắc nhở.
class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier({
    required this.repository,
    required this.notificationService,
    AppSettings? initialSettings,
  }) : super(initialSettings ?? const AppSettings());

  final SettingsRepository repository;
  final NotificationService notificationService;

  Future<void> load() async {
    state = await repository.loadSettings();
  }

  Future<void> setDarkMode(bool isDarkMode) async {
    final updated = state.copyWith(isDarkMode: isDarkMode);
    state = updated;
    await repository.saveSettings(updated);
  }

  Future<void> toggleDarkMode() async {
    await setDarkMode(!state.isDarkMode);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final updated = state.copyWith(notificationsEnabled: enabled);
    state = updated;
    await repository.saveSettings(updated);

    if (!enabled) {
      await notificationService.cancelAllReminders();
    }
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  final repository = ref.watch(settingsRepositoryProvider);
  final notificationService = ref.watch(notificationServiceProvider);
  return SettingsNotifier(
    repository: repository,
    notificationService: notificationService,
  );
});
