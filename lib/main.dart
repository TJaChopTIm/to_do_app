import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:to_do_app/core/constants/app_constants.dart';
import 'package:to_do_app/core/router/app_router.dart';
import 'package:to_do_app/core/services/notification_service.dart';
import 'package:to_do_app/core/theme/app_theme.dart';
import 'package:to_do_app/data/datasources/settings_local_datasource.dart';
import 'package:to_do_app/data/datasources/todo_local_datasource.dart';
import 'package:to_do_app/data/repositories/local_todo_repository.dart';
import 'package:to_do_app/data/repositories/settings_repository.dart';
import 'package:to_do_app/features/todo/providers/settings_providers.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo định dạng ngày giờ tiếng Việt cho gói `intl`.
  await initializeDateFormatting('vi_VN');

  // Khởi tạo Hive offline storage (hoạt động trên Android, iOS và Web).
  await Hive.initFlutter();
  final tasksBox = await Hive.openBox<String>(AppConstants.tasksBoxName);
  final settingsBox = await Hive.openBox<String>(AppConstants.settingsBoxName);

  final todoRepository = LocalTodoRepository(TodoLocalDatasource(tasksBox));
  final settingsRepository =
      LocalSettingsRepository(SettingsLocalDatasource(settingsBox));
  final initialSettings = await settingsRepository.loadSettings();

  // Khởi tạo dịch vụ thông báo cục bộ.
  final notificationService = LocalNotificationService();
  await notificationService.initialize();

  runApp(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(todoRepository),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        notificationServiceProvider.overrideWithValue(notificationService),
        settingsProvider.overrideWith(
          (ref) => SettingsNotifier(
            repository: settingsRepository,
            notificationService: notificationService,
            initialSettings: initialSettings,
          ),
        ),
      ],
      child: const TodoApp(),
    ),
  );
}

class TodoApp extends ConsumerWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(settingsProvider);

    return MaterialApp.router(
      title: 'To-Do App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('vi', 'VN'),
      supportedLocales: const [
        Locale('vi', 'VN'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
