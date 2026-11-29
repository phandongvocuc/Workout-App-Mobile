import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'data/repositories/prefs_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/daily_goal_provider.dart';
import 'providers/exercise_provider.dart';
import 'providers/notification_settings_provider.dart';
import 'providers/schedule_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/water_provider.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize notification service and timezone database
  final notificationService = NotificationService();
  await notificationService.initialize();

  // 2. Initialize SharedPreferences repository
  final prefsRepository = await PrefsRepository.create();

  // 3. Initialize providers
  final authProvider = AuthProvider(prefsRepository);
  final themeProvider = ThemeProvider(prefsRepository);
  final notificationSettingsProvider =
      NotificationSettingsProvider(prefsRepository);
  final scheduleProvider = ScheduleProvider(authProvider);
  final exerciseProvider = ExerciseProvider(authProvider);
  final waterProvider = WaterProvider(authProvider);
  final dailyGoalProvider = DailyGoalProvider(authProvider);

  // 4. If user already has a saved session, load their PostgreSQL schedule
  if (authProvider.isAuthenticated) {
    await scheduleProvider.loadSchedule(
      leadMinutes: notificationSettingsProvider.reminderLeadMinutes,
      notificationsEnabled: notificationSettingsProvider.notificationsEnabled,
    );
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<NotificationSettingsProvider>.value(
          value: notificationSettingsProvider,
        ),
        ChangeNotifierProvider<ScheduleProvider>.value(value: scheduleProvider),
        ChangeNotifierProvider<ExerciseProvider>.value(value: exerciseProvider),
        ChangeNotifierProvider<WaterProvider>.value(value: waterProvider),
        ChangeNotifierProvider<DailyGoalProvider>.value(value: dailyGoalProvider),
      ],
      child: const HydroFitApp(),
    ),
  );
}
