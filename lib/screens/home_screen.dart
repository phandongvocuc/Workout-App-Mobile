import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../providers/daily_goal_provider.dart';
import '../providers/exercise_provider.dart';
import '../providers/notification_settings_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/water_provider.dart';
import 'account/account_screen.dart';
import 'diet/diet_screen.dart';
import 'schedule/schedule_screen.dart';
import 'training/training_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Schedule is index 0 (first from the left) as the main menu
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    ScheduleScreen(key: PageStorageKey('tab_schedule')),
    TrainingScreen(key: PageStorageKey('tab_training')),
    DietScreen(key: PageStorageKey('tab_diet')),
    AccountScreen(key: PageStorageKey('tab_account')),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifSettings = context.read<NotificationSettingsProvider>();
      context.read<ScheduleProvider>().loadSchedule(
            leadMinutes: notifSettings.reminderLeadMinutes,
            notificationsEnabled: notifSettings.notificationsEnabled,
          );
      context.read<ExerciseProvider>().loadExercises();
      context.read<WaterProvider>().loadWaterHistory();
      context.read<DailyGoalProvider>().loadWeeklyGoals();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: AppStrings.navSchedule,
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: AppStrings.navTraining,
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant),
            label: AppStrings.navDiet,
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: AppStrings.navAccount,
          ),
        ],
      ),
    );
  }
}
