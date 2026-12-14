import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'package:to_do_app/core/constants/app_constants.dart';
import 'package:to_do_app/data/models/app_settings.dart';

/// Nguồn dữ liệu cục bộ sử dụng Hive để lưu lựa chọn theme và cài đặt thông báo.
class SettingsLocalDatasource {
  SettingsLocalDatasource(this._box);

  final Box<String> _box;

  AppSettings getSettings() {
    final raw = _box.get(AppConstants.settingsKey);
    if (raw == null) {
      return const AppSettings();
    }
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _box.put(
      AppConstants.settingsKey,
      jsonEncode(settings.toJson()),
    );
  }
}
