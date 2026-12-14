import 'package:to_do_app/data/datasources/settings_local_datasource.dart';
import 'package:to_do_app/data/models/app_settings.dart';

/// Hợp đồng Repository quản lý cài đặt người dùng.
abstract class SettingsRepository {
  Future<AppSettings> loadSettings();
  Future<void> saveSettings(AppSettings settings);
}

/// Triển khai lưu cài đặt offline bằng Hive.
class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this._datasource);

  final SettingsLocalDatasource _datasource;

  @override
  Future<AppSettings> loadSettings() async {
    return _datasource.getSettings();
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await _datasource.saveSettings(settings);
  }
}
